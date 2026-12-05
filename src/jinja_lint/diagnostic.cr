require "json"

module JinjaLint
  enum Severity
    Error
    Warning
  end

  # A single rule finding, located at a path and a 1-based line.
  #
  # `column` is optional because krikri-jinja's lexer and parser report lines
  # only; source-text rules that scan for a column can fill it in later.
  struct Diagnostic
    getter rule_id : String
    getter rule_name : String
    getter severity : Severity
    getter path : String
    getter line : Int32
    getter column : Int32?
    getter message : String

    def initialize(@rule_id : String, @rule_name : String, @severity : Severity,
                   @path : String, @line : Int32, @column : Int32? = nil,
                   @message : String = "")
    end

    def severity_label : String
      @severity.to_s.downcase
    end

    # The same finding with a different severity: `--warn` reports a rule's
    # findings as warnings instead of errors.
    def with_severity(severity : Severity) : Diagnostic
      Diagnostic.new(
        rule_id: @rule_id,
        rule_name: @rule_name,
        severity: severity,
        path: @path,
        line: @line,
        column: @column,
        message: @message,
      )
    end

    # Findings are ordered by file, then position, then rule so that output is
    # stable across runs and diffable in CI.
    def sort_key : Tuple(String, Int32, Int32, String)
      {@path, @line, @column || 0, @rule_id}
    end

    def to_s(io : IO) : Nil
      io << @path << ':' << @line
      if column = @column
        io << ':' << column
      end
      io << ": " << severity_label << '[' << @rule_id << "] " << @message
    end

    def to_json(json : JSON::Builder) : Nil
      json.object do
        json.field "path", @path
        json.field "line", @line
        if column = @column
          json.field "column", column
        end
        json.field "severity", severity_label
        json.field "rule", @rule_id
        json.field "name", @rule_name
        json.field "message", @message
      end
    end
  end
end
