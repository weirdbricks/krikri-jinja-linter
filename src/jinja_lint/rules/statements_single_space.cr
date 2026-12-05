module JinjaLint
  module Rules
    # S3 - a `{% %}` statement is separated from its delimiters by exactly one
    # space: `{% if x %}`, not `{%if x%}` and not `{%  if x  %}`.
    #
    # Trim markers are part of the delimiter, so `{%- if x -%}` is clean: the
    # check runs on `Segment#body`, which has them removed. Tabs are S5's
    # finding, and multiline or otherwise unusual inner whitespace still counts
    # as "not a single space" here.
    class StatementsSingleSpace < Rule
      def id : String
        "S3"
      end

      def name : String
        "jinja-statements-single-space"
      end

      def description : String
        "Jinja statements must be separated from their delimiters by a single space."
      end

      def run(source : Source) : Array(Diagnostic)
        found = [] of Diagnostic
        Scanner.segments(source.text).each do |segment|
          next unless segment.statement?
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
              message: "a jinja statement must be enclosed by a single space",
            )
          end
        end
        found
      end
    end
  end
end
