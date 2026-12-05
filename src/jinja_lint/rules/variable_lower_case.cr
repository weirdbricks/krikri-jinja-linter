module JinjaLint
  module Rules
    # V1 - variable names are lower case: `{{ user_name }}`, not `{{ userName }}`.
    #
    # Only variables referenced in a `{{ }}` expression are checked. Names that
    # belong to another value or to the engine itself (attributes, filters,
    # keyword arguments, dict keys, test names, `None` and friends) are skipped;
    # see `Identifier`.
    class VariableLowerCase < Rule
      def id : String
        "V1"
      end

      def name : String
        "jinja-variable-lower-case"
      end

      def description : String
        "Variable names must be lower case."
      end

      def run(source : Source) : Array(Diagnostic)
        found = [] of Diagnostic
        Scanner.segments(source.text).each do |segment|
          next unless segment.expression?
          body, offset = segment.body
          Identifier.each(body, offset) do |variable, position|
            next unless variable.each_char.any?(&.uppercase?)
            line, column = source.line_column(position)
            found << Diagnostic.new(
              rule_id: id,
              rule_name: name,
              severity: Severity::Warning,
              path: source.path,
              line: line,
              column: column,
              message: "variable #{variable.inspect} must be lower case",
            )
          end
        end
        found
      end
    end
  end
end
