module JinjaLint
  module Rules
    # V2 - variable names are snake_case: `{{ user_name }}`, not `{{ user__name }}`
    # or `{{ _user }}`.
    #
    # A name with an upper case letter is skipped: V1 already reports it, and one
    # badly named variable should be one finding, not two. As with V1, only
    # variables referenced in a `{{ }}` expression are checked; see `Identifier`.
    class VariableFormat < Rule
      # A lower case word, then any number of `_word` parts: `user`,
      # `user_name`, `user_name2`.
      SNAKE_CASE = /\A[a-z][a-z0-9]*(_[a-z0-9]+)*\z/

      def id : String
        "V2"
      end

      def name : String
        "jinja-variable-format"
      end

      def description : String
        "Variable names must be snake_case."
      end

      def run(source : Source) : Array(Diagnostic)
        found = [] of Diagnostic
        Scanner.segments(source.text).each do |segment|
          next unless segment.expression?
          body, offset = segment.body
          Identifier.each(body, offset) do |variable, position|
            next if variable.each_char.any?(&.uppercase?)
            next if variable.matches?(SNAKE_CASE)
            line, column = source.line_column(position)
            found << Diagnostic.new(
              rule_id: id,
              rule_name: name,
              severity: Severity::Warning,
              path: source.path,
              line: line,
              column: column,
              message: "variable #{variable.inspect} must be snake_case",
            )
          end
        end
        found
      end
    end
  end
end
