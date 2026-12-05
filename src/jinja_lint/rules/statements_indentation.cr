module JinjaLint
  module Rules
    # S7 - block tags line up with the tag that opens their block:
    #
    #     {% for item in items %}
    #       {{ item }}
    #     {% endfor %}
    #
    # The closing and mid-block tags of a block (`{% endfor %}`, `{% else %}`,
    # `{% elif %}`, `{% pluralize %}`) must start in the same column as its
    # opener. Nesting depth is tracked from the statements themselves, so this
    # needs no parser and works the same on broken templates.
    #
    # Only a tag that owns its line is checked: a tag in the middle of a line is
    # S6's finding, and a line indented with tabs is S5's. A closing tag whose
    # opener is missing or mismatched is left alone, because S0 reports it.
    class StatementsIndentation < Rule
      # Statements opened by `{% name %}` and closed by `{% endname %}`.
      OPENERS = %w[autoescape block call filter for if macro raw set spaceless trans with]

      # Statements that continue a block instead of opening or closing one.
      MID_TAGS = %w[elif else pluralize]

      # A statement tag that owns its line: the only kind of tag whose column
      # says anything about block structure.
      private record Tag,
        word : String,
        body : String,
        indent : Int32,
        line : Int32,
        column : Int32

      def id : String
        "S7"
      end

      def name : String
        "jinja-statements-indentation"
      end

      def description : String
        "Closing and mid-block tags must line up with the tag that opens their block."
      end

      def run(source : Source) : Array(Diagnostic)
        found = [] of Diagnostic
        stack = [] of {String, Int32}
        tags(source).each do |tag|
          if block_opener?(tag)
            stack << {tag.word, tag.indent}
          elsif tag.word.starts_with?("end")
            check_closer(found, source, stack, tag)
          elsif mid_tag?(tag.word)
            check_mid_tag(found, source, stack, tag)
          end
        end
        found
      end

      # `{% endfor %}` closes the innermost block, so it must share its opener's
      # column. A mismatched closer is a syntax error, which S0 reports.
      private def check_closer(found : Array(Diagnostic), source : Source,
                               stack : Array({String, Int32}), tag : Tag) : Nil
        target = tag.word.byte_slice(3, tag.word.bytesize - 3)
        open = stack.last?
        return if open.nil? || open[0] != target
        stack.pop
        report(found, source, tag, open) if open[1] != tag.indent
      end

      private def check_mid_tag(found : Array(Diagnostic), source : Source,
                                stack : Array({String, Int32}), tag : Tag) : Nil
        open = stack.last?
        return if open.nil? || !mid_tag_fits?(tag.word, open[0])
        report(found, source, tag, open) if open[1] != tag.indent
      end

      private def report(found : Array(Diagnostic), source : Source, tag : Tag,
                         open : {String, Int32}) : Nil
        found << Diagnostic.new(
          rule_id: id,
          rule_name: name,
          severity: Severity::Warning,
          path: source.path,
          line: tag.line,
          column: tag.column,
          message: %(#{tag.word.inspect} must line up with #{open[0].inspect} ) +
                   "(expected column #{open[1] + 1}, found #{tag.indent + 1})",
        )
      end

      # The statements that own their line, in order.
      private def tags(source : Source) : Array(Tag)
        found = [] of Tag
        Scanner.segments(source.text).each do |segment|
          next unless segment.statement?
          opener = segment.offset - 2
          next unless starts_line?(source.text, opener)
          indent = indentation(source.text, opener)
          next if indent.nil?
          body, _body_offset = segment.body
          word = Scanner.first_word(body).try(&.[0])
          next if word.nil?
          line, column = source.line_column(opener)
          found << Tag.new(word, body, indent, line, column)
        end
        found
      end

      # `{% set x = 1 %}` assigns and has no matching `{% endset %}`; only
      # `{% set x %}...{% endset %}` opens a block.
      private def block_opener?(tag : Tag) : Bool
        return false unless OPENERS.includes?(tag.word)
        return !assignment?(tag.body) if tag.word == "set"
        true
      end

      private def mid_tag?(word : String) : Bool
        MID_TAGS.includes?(word)
      end

      private def mid_tag_fits?(word : String, opener : String) : Bool
        case word
        when "elif"
          opener == "if"
        when "pluralize"
          opener == "trans"
        else
          opener == "if" || opener == "for"
        end
      end

      # True when only spaces, tabs or a line break separate the tag from the
      # start of its line, i.e. the tag is the line's first content.
      private def starts_line?(text : String, offset : Int32) : Bool
        index = offset - 1
        while index >= 0
          char = text.byte_at(index).unsafe_chr
          case char
          when '\n'
            return true
          when ' ', '\t', '\r'
            index -= 1
          else
            return false
          end
        end
        true
      end

      # The tag's indent width in spaces, or nil when the line is indented with
      # a tab (S5 owns that) or the tag is not the line's first content.
      private def indentation(text : String, offset : Int32) : Int32?
        index = offset - 1
        width = 0
        while index >= 0
          char = text.byte_at(index).unsafe_chr
          return width if char == '\n'
          return if char == '\t'
          return unless char == ' ' || char == '\r'
          width += 1 if char == ' '
          index -= 1
        end
        width
      end

      # Whether a `{% set %}` body assigns (`set x = 1`, `set ns.x = 1`) rather
      # than opening a block (`set x`). `==`, `!=`, `<=` and `>=` are
      # comparisons, not assignment.
      private def assignment?(body : String) : Bool
        index = 0
        size = body.bytesize
        while index < size
          char = body.byte_at(index).unsafe_chr
          if char == '\'' || char == '"'
            index = Scanner.skip_string(body, index)
            next
          end
          if char == '='
            before = index > 0 ? body.byte_at(index - 1).unsafe_chr : nil
            after = index + 1 < size ? body.byte_at(index + 1).unsafe_chr : nil
            return true unless before == '=' || before == '!' || before == '<' ||
                               before == '>' || after == '='
          end
          index += 1
        end
        false
      end
    end
  end
end
