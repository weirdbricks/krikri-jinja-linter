module JinjaLint
  module Rules
    # S6 - a `{% %}` statement uses plain delimiters, without the whitespace-trim
    # markers: `{%- if x %}`, `{%+ if x %}` and `{% if x -%}` are all findings.
    #
    # The markers are valid Jinja2, but they make the rendered whitespace around
    # a statement depend on characters that are easy to miss in review, and the
    # tag reads differently from the statement it holds. Expressions are not
    # checked: `{{- name -}}` trims only around a value, and S1 keeps its inner
    # spacing honest.
    class StatementsDelimiter < Rule
      def id : String
        "S6"
      end

      def name : String
        "jinja-statements-delimiter"
      end

      def description : String
        "Jinja statements must not use {%- or {%+ or -%} as delimiters."
      end

      def run(source : Source) : Array(Diagnostic)
        found = [] of Diagnostic
        Scanner.segments(source.text).each do |segment|
          next unless segment.statement?
          next unless trimmed?(segment.text)
          line, column = source.line_column(segment.offset - 2)
          found << Diagnostic.new(
            rule_id: id,
            rule_name: name,
            severity: Severity::Warning,
            path: source.path,
            line: line,
            column: column,
            message: "a jinja statement must not use a whitespace-trim marker as a delimiter",
          )
        end
        found
      end

      # `Segment#text` keeps the markers, since they belong to the delimiters.
      private def trimmed?(text : String) : Bool
        return true if text.starts_with?('-') || text.starts_with?('+')
        text.ends_with?('-')
      end
    end
  end
end
