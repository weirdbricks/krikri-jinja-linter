module JinjaLint
  module Rules
    # S0 - the template must parse as valid Jinja2.
    #
    # This is the only rule that uses the engine: it runs the krikri-jinja
    # parser over the template text and turns a TemplateError into a finding.
    # Everything after S0 (spacing, delimiters, casing) is a source-text check
    # and needs no engine support.
    #
    # Prototype note: krikri-jinja raises every lexer/parser failure as
    # TemplateError with `kind` left at its Runtime default, so this rule must
    # not filter on `kind`; any TemplateError out of the parser is a syntax
    # finding.
    class SyntaxError < Rule
      def id : String
        "S0"
      end

      def name : String
        "jinja-syntax-error"
      end

      def description : String
        "Template must parse as valid Jinja2."
      end

      def run(source : Source) : Array(Diagnostic)
        KrikriJinja::Parser.parse(source.text)
        [] of Diagnostic
      rescue error : KrikriJinja::TemplateError
        [Diagnostic.new(
          rule_id: id,
          rule_name: name,
          severity: Severity::Error,
          path: source.path,
          line: reported_line(error, source),
          column: error.column,
          message: error.raw_message,
        )]
      end

      # krikri-jinja reports the line of the opening tag for lexer failures and
      # the offending token's line for parser failures, which is what an editor
      # wants. Clamp to the file only for the degenerate cases (an empty
      # template, or a line past the end) so every finding can be jumped to.
      private def reported_line(error : KrikriJinja::TemplateError, source : Source) : Int32
        line = error.line
        line = 1 if line < 1
        last = source.line_count
        line = last if last > 0 && line > last
        line
      end
    end
  end
end
