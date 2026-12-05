module JinjaLint
  module Rules
    # S5 - jinja constructs and the indentation of the lines that hold them use
    # spaces, never tabs, so a template renders the same whatever tab width an
    # editor or terminal picks.
    #
    # Two places are checked: a tab inside a `{{ }}` or `{% %}` body, and a tab
    # in the leading whitespace of a line that holds a construct. Comments are
    # prose and are not linted. Findings are reported once per line, at the first
    # offending tab, because one wrongly tab-indented line is one problem.
    class StatementsNoTabs < Rule
      def id : String
        "S5"
      end

      def name : String
        "jinja-statements-no-tabs"
      end

      def description : String
        "Jinja constructs and their indentation must not contain tabs."
      end

      def run(source : Source) : Array(Diagnostic)
        text = source.text
        segments = Scanner.segments(text)
        positions = tabs_inside(segments)
        positions.concat(tabs_in_jinja_indentation(source, segments))

        found = [] of Diagnostic
        reported = Set(Int32).new
        positions.sort!.each do |position|
          line, column = source.line_column(position)
          next unless reported.add?(line)
          found << Diagnostic.new(
            rule_id: id,
            rule_name: name,
            severity: Severity::Warning,
            path: source.path,
            line: line,
            column: column,
            message: "jinja constructs must not use tabs",
          )
        end
        found
      end

      private def tabs_inside(segments : Array(Segment)) : Array(Int32)
        found = [] of Int32
        segments.each do |segment|
          next if segment.comment?
          body, offset = segment.body
          index = 0
          while index < body.bytesize
            found << offset + index if body.byte_at(index).unsafe_chr == '\t'
            index += 1
          end
        end
        found
      end

      # Tabs in the leading whitespace of a line, but only on lines that lint as
      # jinja: plain text in a template may be indented however its author likes.
      private def tabs_in_jinja_indentation(source : Source, segments : Array(Segment)) : Array(Int32)
        jinja_lines = Set(Int32).new
        segments.each do |segment|
          next if segment.comment?
          line, _column = source.line_column(segment.offset - 2)
          jinja_lines.add(line)
        end

        found = [] of Int32
        text = source.text
        index = 0
        line = 1
        indenting = true
        while index < text.bytesize
          char = text.byte_at(index).unsafe_chr
          if char == '\n'
            line += 1
            indenting = true
          elsif char == '\t'
            found << index if indenting && jinja_lines.includes?(line)
          elsif char != ' ' && char != '\r'
            indenting = false
          end
          index += 1
        end
        found
      end
    end
  end
end
