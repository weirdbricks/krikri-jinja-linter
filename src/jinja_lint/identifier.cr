module JinjaLint
  # Finds the variable references in a tag body: the identifiers that name a
  # value the engine looks up for the template. V1 and V2 are the rules that
  # care about their spelling.
  #
  # Skipped on purpose, because they are not variables: quoted strings,
  # attribute names after a dot (`user.Name`), filter names after a pipe
  # (`| toJson`), keyword argument names (`f(Name=1)`), dict keys
  # (`{'Name': 1}`), the name of a test right after `is`, and Jinja keywords and
  # literals (`and`, `None`, ...).
  module Identifier
    KEYWORDS = %w[
      and as else false False for from if import in is none None not or
      true True with
    ]

    # Yields each variable name in `text` with its byte offset in the template.
    # `offset` is where `text` starts, so callers pass one tag body at a time and
    # get absolute positions back.
    def self.each(text : String, offset : Int32, & : String, Int32 ->) : Nil
      index = 0
      size = text.bytesize
      while index < size
        char = text.byte_at(index).unsafe_chr
        if char == '\'' || char == '"'
          index = Scanner.skip_string(text, index)
        elsif Scanner.word_start?(char)
          start = index
          index += 1
          while index < size && Scanner.word_char?(text.byte_at(index).unsafe_chr)
            index += 1
          end
          name = text.byte_slice(start, index - start)
          yield name, offset + start if variable?(text, start, index, name)
        else
          index += 1
        end
      end
    end

    # An identifier is a variable reference unless it is a keyword, a name the
    # engine reaches through another value (an attribute, a filter or a keyword
    # argument), a dict key, or a test name.
    private def self.variable?(text : String, start : Int32, stop : Int32, name : String) : Bool
      return false if KEYWORDS.includes?(name)
      before = char_before(text, start)
      return false if before == '.' || before == '|'
      return false if test_name?(text, start)
      after = char_after(text, stop)
      return false if after == ':'
      # `Name=` is a keyword argument; `Name==` is a comparison, so it counts.
      return false if after == '=' && char_after(text, stop + 1) != '='
      true
    end

    private def self.char_before(text : String, index : Int32) : Char?
      position = index - 1
      while position >= 0 && text.byte_at(position).unsafe_chr.whitespace?
        position -= 1
      end
      position >= 0 ? text.byte_at(position).unsafe_chr : nil
    end

    private def self.char_after(text : String, index : Int32) : Char?
      position = index
      while position < text.bytesize && text.byte_at(position).unsafe_chr.whitespace?
        position += 1
      end
      position < text.bytesize ? text.byte_at(position).unsafe_chr : nil
    end

    # A test name (`x is defined`, `x is not defined`) belongs to the engine, not
    # to the template: it names a test, never a variable, so V1 and V2 skip it.
    private def self.test_name?(text : String, index : Int32) : Bool
      position = index
      loop do
        word = word_before(text, position)
        return false if word.nil?
        return true if word[0] == "is"
        return false unless word[0] == "not"
        position = word[1]
      end
    end

    # The word just before `index`, ignoring whitespace, with the offset it
    # starts at, or nil when the previous token is not a word.
    private def self.word_before(text : String, index : Int32) : {String, Int32}?
      stop = index
      while stop > 0 && text.byte_at(stop - 1).unsafe_chr.whitespace?
        stop -= 1
      end
      start = stop
      while start > 0 && Scanner.word_char?(text.byte_at(start - 1).unsafe_chr)
        start -= 1
      end
      return if start == stop
      {text.byte_slice(start, stop - start), start}
    end
  end
end
