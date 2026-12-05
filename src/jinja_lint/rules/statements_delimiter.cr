module JinjaLint
  module Rules
    # S2 - a jinja statement goes in `{% %}`, never in `{{ }}`.
    #
    # `{{ endfor }}` and `{{ block }}` parse as ordinary expressions, so they
    # render as undefined variables instead of opening or closing a block, and
    # S0 cannot see the mistake. This rule looks at the first word of every
    # `{{ }}` tag and reports it when the word is a block keyword.
    class StatementsDelimiter < Rule
      # Openers, closers and mid-block tags: never valid as an expression.
      KEYWORDS = %w[
        autoescape block break call continue do elif else endautoescape
        endblock endcall endfilter endfor endif endmacro endraw endset
        endtrans endwith extends filter for from if import include macro
        pluralize raw set trans with
      ]

      def id : String
        "S2"
      end

      def name : String
        "jinja-statements-delimiter"
      end

      def description : String
        "Jinja statements must use {% %} delimiters, not {{ }}."
      end

      def run(source : Source) : Array(Diagnostic)
        found = [] of Diagnostic
        Scanner.segments(source.text).each do |segment|
          next unless segment.expression?
          text, offset = segment.body
          word = first_word(text)
          next if word.nil? || !KEYWORDS.includes?(word[0])
          line, column = source.line_column(offset + word[1])
          found << Diagnostic.new(
            rule_id: id,
            rule_name: name,
            severity: Severity::Warning,
            path: source.path,
            line: line,
            column: column,
            message: "statement keyword #{word[0].inspect} must use {% %} delimiters",
          )
        end
        found
      end

      # The first word inside a tag and its byte offset, or nil when the tag
      # starts with something that cannot be a keyword.
      private def first_word(text : String) : {String, Int32}?
        index = 0
        size = text.bytesize
        while index < size && text.byte_at(index).unsafe_chr.whitespace?
          index += 1
        end
        start = index
        while index < size && Scanner.word_char?(text.byte_at(index).unsafe_chr)
          index += 1
        end
        return if index == start
        {text.byte_slice(start, index - start), start}
      end
    end
  end
end
