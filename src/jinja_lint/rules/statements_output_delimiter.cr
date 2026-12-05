module JinjaLint
  module Rules
    # S8 - a jinja statement goes in `{% %}`, never in `{{ }}`.
    #
    # `{{ endfor }}` and `{{ block }}` parse as ordinary expressions, so they
    # render as undefined variables instead of opening or closing a block, and
    # S0 cannot see the mistake. This rule looks at the first word of every
    # `{{ }}` tag and reports it when the word is a statement keyword.
    #
    # j2lint has no rule for this; it is this project's own addition, which is
    # why its ID sits outside the upstream S0-S7 block.
    class StatementsOutputDelimiter < Rule
      # Openers, closers and mid-block tags: never valid as an expression.
      KEYWORDS = %w[
        autoescape block break call continue do elif else endautoescape
        endblock endcall endfilter endfor endif endmacro endraw endset
        endspaceless endtrans endwith extends filter for from if import
        include macro pluralize raw set spaceless trans with
      ]

      def id : String
        "S8"
      end

      def name : String
        "jinja-statements-output-delimiter"
      end

      def description : String
        "Jinja statements must use {% %} delimiters, not {{ }}."
      end

      def run(source : Source) : Array(Diagnostic)
        found = [] of Diagnostic
        Scanner.segments(source.text).each do |segment|
          next unless segment.expression?
          text, offset = segment.body
          word = Scanner.first_word(text)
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
    end
  end
end
