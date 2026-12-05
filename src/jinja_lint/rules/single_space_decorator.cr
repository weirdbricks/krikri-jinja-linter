module JinjaLint
  module Rules
    # S1 - a `{{ }}` expression is separated from its delimiters by exactly one
    # space: `{{ name }}`, not `{{name}}` and not `{{  name  }}`.
    #
    # The decorator is the `{{` / `}}` pair, hence the rule name. Trim markers
    # are part of the delimiter, so `{{- name -}}` is clean; tabs are S5's
    # finding.
    class SingleSpaceDecorator < Rule
      def id : String
        "S1"
      end

      def name : String
        "single-space-decorator"
      end

      def description : String
        "Jinja expressions must be separated from their delimiters by a single space."
      end

      def run(source : Source) : Array(Diagnostic)
        found = [] of Diagnostic
        Scanner.segments(source.text).each do |segment|
          next unless segment.expression?
          text, offset = segment.body
          DecoratorSpace.violations(text, offset).each do |position|
            line, column = source.line_column(position)
            found << Diagnostic.new(
              rule_id: id,
              rule_name: name,
              severity: Severity::Warning,
              path: source.path,
              line: line,
              column: column,
              message: "a jinja expression must be enclosed by a single space",
            )
          end
        end
        found
      end
    end
  end
end
