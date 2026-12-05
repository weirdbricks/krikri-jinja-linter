module JinjaLint
  module Rules
    # S7 - one `{% %}` statement per line. Stacked statements
    # (`{% if a %}{% endif %}`) hide block structure from a reader and make a
    # diff point at a whole line for a one-tag change.
    #
    # The second and later statements on a line are reported, at their own
    # column. `{{ }}` expressions do not count: several values on one line is
    # ordinary prose, and S1 keeps their spacing honest.
    class SingleStatementPerLine < Rule
      def id : String
        "S7"
      end

      def name : String
        "single-statement-per-line"
      end

      def description : String
        "Only one jinja statement is allowed per line."
      end

      def run(source : Source) : Array(Diagnostic)
        found = [] of Diagnostic
        used_lines = Set(Int32).new
        Scanner.segments(source.text).each do |segment|
          next unless segment.statement?
          line, column = source.line_column(segment.offset - 2)
          if used_lines.includes?(line)
            found << Diagnostic.new(
              rule_id: id,
              rule_name: name,
              severity: Severity::Warning,
              path: source.path,
              line: line,
              column: column,
              message: "only one jinja statement is allowed per line",
            )
          else
            used_lines.add(line)
          end
        end
        found
      end
    end
  end
end
