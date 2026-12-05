module JinjaLint
  # One jinja construct in a template: a whole `{{ ... }}`, `{% ... %}` or
  # `{# ... #}` span, with the text between the delimiters and where it starts.
  #
  # Source-text rules (S1 and up) walk these spans instead of the raw template,
  # so braces in prose or in a shell snippet are not mistaken for tags. The
  # scan is deliberately shallow: it finds the matching closer and respects
  # quoted strings, and leaves "is this valid Jinja" to S0.
  struct Segment
    enum Kind
      Expression
      Statement
      Comment
    end

    getter kind : Kind

    # The text between the delimiters, trim markers included.
    getter text : String

    # Byte offset of `text`'s first character within the template.
    getter offset : Int32

    def initialize(@kind : Kind, @text : String, @offset : Int32)
    end

    def expression? : Bool
      @kind.expression?
    end

    def statement? : Bool
      @kind.statement?
    end

    def comment? : Bool
      @kind.comment?
    end

    # The text with a whitespace-trim marker (`{{-`, `+}}`, `-%}`) removed, and
    # the byte offset of the returned text. Jinja treats the marker as part of
    # the delimiter, so `{{ a -}}` is `{{ a }}` plus trimming, not a trailing
    # minus.
    def body : {String, Int32}
      text = @text
      offset = @offset
      if text.starts_with?('-') || text.starts_with?('+')
        text = text.byte_slice(1, text.bytesize - 1)
        offset += 1
      end
      if text.ends_with?('-') || text.ends_with?('+')
        text = text.byte_slice(0, text.bytesize - 1)
      end
      {text, offset}
    end
  end

  # Finds the jinja constructs in a template, and carries the small lexical
  # helpers (strings, words) the source-text rules need.
  module Scanner
    # The constructs in order of appearance. An unclosed tag ends the scan
    # silently: S0 reports it once, with a line number.
    def self.segments(text : String) : Array(Segment)
      segments = [] of Segment
      index = 0
      size = text.bytesize
      while index < size
        opener = opener_at(text, index)
        if opener.nil?
          index += 1
          next
        end
        kind, closer = opener
        body_start = index + 2
        close = find_closer(text, body_start, closer, kind)
        break if close.nil?
        segments << Segment.new(kind, text.byte_slice(body_start, close - body_start), body_start)
        index = close + 2
        index = end_of_raw(text, index) if kind.statement? && raw_opener?(text, body_start, close)
      end
      segments
    end

    # The first word of a tag body and its byte offset, or nil when the body
    # does not start with a word (`{{ 1 + }}`). The rules that classify a
    # statement by its leading keyword use it.
    def self.first_word(text : String) : {String, Int32}?
      index = 0
      size = text.bytesize
      while index < size && text.byte_at(index).unsafe_chr.whitespace?
        index += 1
      end
      start = index
      return if start >= size || !word_start?(text.byte_at(start).unsafe_chr)
      while index < size && word_char?(text.byte_at(index).unsafe_chr)
        index += 1
      end
      return if index == start
      {text.byte_slice(start, index - start), start}
    end

    # The index just past the quoted string that starts at `index`. An
    # unterminated string runs to the end of the text.
    def self.skip_string(text : String, index : Int32) : Int32
      quote = text.byte_at(index).unsafe_chr
      index += 1
      size = text.bytesize
      while index < size
        char = text.byte_at(index).unsafe_chr
        case char
        when '\\'
          index += 2
        when quote
          return index + 1
        else
          index += 1
        end
      end
      size
    end

    # True for the characters a jinja identifier or keyword is made of.
    def self.word_char?(char : Char) : Bool
      char.ascii_letter? || char.ascii_number? || char == '_'
    end

    # True for the characters a word can start with.
    def self.word_start?(char : Char) : Bool
      char.ascii_letter? || char == '_'
    end

    private def self.raw_opener?(text : String, body_start : Int32, close : Int32) : Bool
      body = text.byte_slice(body_start, close - body_start)
      first_word(body).try(&.[0]) == "raw"
    end

    # `{% raw %}` holds template text the engine copies verbatim, so a `{{ }}`
    # inside it is not a tag to lint. The scan resumes at the `{% endraw %}`
    # opener, which is then found like any other statement.
    private def self.end_of_raw(text : String, from : Int32) : Int32
      index = from
      while index < text.bytesize
        if matches_at?(text, index, "{%")
          close = find_tag_closer(text, index + 2, "%}")
          if close
            body = text.byte_slice(index + 2, close - index - 2)
            return index if first_word(body).try(&.[0]) == "endraw"
            index = close + 2
            next
          end
        end
        index += 1
      end
      text.bytesize
    end

    private def self.opener_at(text : String, index : Int32) : {Segment::Kind, String}?
      return unless text.byte_at(index).unsafe_chr == '{'
      return if index + 1 >= text.bytesize
      case text.byte_at(index + 1).unsafe_chr
      when '{'
        {Segment::Kind::Expression, "}}"}
      when '%'
        {Segment::Kind::Statement, "%}"}
      when '#'
        {Segment::Kind::Comment, "#}"}
      end
    end

    private def self.find_closer(text : String, from : Int32, closer : String, kind : Segment::Kind) : Int32?
      return find_comment_closer(text, from, closer) if kind.comment?
      find_tag_closer(text, from, closer)
    end

    # A comment is text all the way to `#}`: an apostrophe in it is prose, not a
    # quote, so this scan does not skip strings.
    private def self.find_comment_closer(text : String, from : Int32, closer : String) : Int32?
      index = from
      while index < text.bytesize
        return index if matches_at?(text, index, closer)
        index += 1
      end
      nil
    end

    # `{{ {'a': 1} }}` ends after the closing brace of the dict, not at the first
    # `}}`, so brackets are balanced before a closer counts.
    private def self.find_tag_closer(text : String, from : Int32, closer : String) : Int32?
      index = from
      size = text.bytesize
      depth = 0
      while index < size
        char = text.byte_at(index).unsafe_chr
        if char == '\'' || char == '"'
          index = skip_string(text, index)
          next
        end
        return index if depth == 0 && matches_at?(text, index, closer)
        case char
        when '(', '[', '{'
          depth += 1
        when ')', ']', '}'
          depth -= 1 if depth > 0
        end
        index += 1
      end
      nil
    end

    private def self.matches_at?(text : String, index : Int32, needle : String) : Bool
      index + needle.bytesize <= text.bytesize &&
        text.byte_slice(index, needle.bytesize) == needle
    end
  end
end
