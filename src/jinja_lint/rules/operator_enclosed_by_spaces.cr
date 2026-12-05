module JinjaLint
  module Rules
    # S1 - symbolic operators must be enclosed by spaces, so `{{ a+b }}` and
    # `{{ title|upper }}` read like `{{ a + b }}` and `{{ title | upper }}`.
    #
    # The check runs over the text inside `{{ }}` and `{% %}` only, skipping
    # comments and quoted strings, so `{{ "a+b" }}` is clean. Unary and splat
    # positions are exempt: `{{ -1 }}`, `{{ x == -1 }}`, `{{ f(*args) }}`.
    #
    # `=` is not checked: keyword arguments (`default("x", true=false)`) and
    # `{% set x = 1 %}` are assignment, not comparison, and S3 covers the
    # spacing around them.
    class OperatorEnclosedBySpaces < Rule
      # Longest first: `==` must win over `=`, `**` over `*`, `>=` over `>`.
      OPERATORS = %w[== != <= >= // ** ~ + - * / % | < >]

      # Words after which a `-`, `+` or `*` starts a term instead of operating
      # on one: `{{ a if b else -1 }}`.
      UNARY_KEYWORDS = %w[and else if in is not or]

      def id : String
        "S1"
      end

      def name : String
        "operator-enclosed-by-spaces"
      end

      def description : String
        "Operators must be enclosed by spaces."
      end

      def run(source : Source) : Array(Diagnostic)
        found = [] of Diagnostic
        Scanner.segments(source.text).each do |segment|
          next if segment.comment?
          text, offset = segment.body
          scan(text, offset) do |operator, position|
            found << diagnostic(source, operator, position)
          end
        end
        found
      end

      private def diagnostic(source : Source, operator : String, offset : Int32) : Diagnostic
        line, column = source.line_column(offset)
        Diagnostic.new(
          rule_id: id,
          rule_name: name,
          severity: Severity::Warning,
          path: source.path,
          line: line,
          column: column,
          message: "operator #{operator.inspect} must be enclosed by spaces",
        )
      end

      # Walks one tag's text, yielding every binary operator that lacks
      # whitespace on one of its sides. `offset` is where the text starts in the
      # template, so findings carry an absolute position.
      private def scan(text : String, offset : Int32, &block : String, Int32 ->) : Nil
        index = 0
        size = text.bytesize
        # Whether the previous token can be the left operand of an operator.
        value = false
        while index < size
          char = text.byte_at(index).unsafe_chr
          if char == '\'' || char == '"'
            index = Scanner.skip_string(text, index)
            value = true
          elsif char.whitespace?
            index += 1
          elsif operator = operator_at(text, index)
            if value && !enclosed?(text, index, operator)
              block.call(operator, offset + index)
            end
            value = false
            index += operator.bytesize
          else
            value, index = term(text, index)
          end
        end
      end

      # Consumes one token that is neither an operator nor whitespace, and says
      # whether it can be the left operand of an operator. A digit and a closing
      # bracket end a term; a bare word is a value unless it is a keyword.
      private def term(text : String, index : Int32) : {Bool, Int32}
        char = text.byte_at(index).unsafe_chr
        return {value_char?(char), index + 1} unless Scanner.word_start?(char)
        start = index
        index += 1
        while index < text.bytesize && Scanner.word_char?(text.byte_at(index).unsafe_chr)
          index += 1
        end
        {!UNARY_KEYWORDS.includes?(text.byte_slice(start, index - start)), index}
      end

      private def value_char?(char : Char) : Bool
        char.ascii_number? || char == ')' || char == ']' || char == '}'
      end

      private def operator_at(text : String, index : Int32) : String?
        OPERATORS.find do |operator|
          index + operator.bytesize <= text.bytesize &&
            text.byte_slice(index, operator.bytesize) == operator
        end
      end

      # Any whitespace on both sides is enough; S3 is the rule that asks for
      # exactly one space. An operator at the very edge of a tag is a missing
      # operand, which is S0's finding, so it is not reported here.
      private def enclosed?(text : String, index : Int32, operator : String) : Bool
        before : Char? = nil
        before = text.byte_at(index - 1).unsafe_chr if index > 0
        after_index = index + operator.bytesize
        after : Char? = nil
        after = text.byte_at(after_index).unsafe_chr if after_index < text.bytesize
        (before.nil? || before.whitespace?) && (after.nil? || after.whitespace?)
      end
    end
  end
end
