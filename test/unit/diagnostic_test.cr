require "../minitest_helper"

private def syntax_diagnostic(column : Int32? = nil)
  JinjaLint::Diagnostic.new(
    rule_id: "S0",
    rule_name: "jinja-syntax-error",
    severity: JinjaLint::Severity::Error,
    path: "t.j2",
    line: 7,
    column: column,
    message: "unclosed tag",
  )
end

private def warning_diagnostic(path = "t.j2", line = 7)
  JinjaLint::Diagnostic.new(
    rule_id: "V1",
    rule_name: "jinja-variable-lower-case",
    severity: JinjaLint::Severity::Warning,
    path: path,
    line: line,
    message: "variable is not lower case",
  )
end

describe JinjaLint::Diagnostic do
  it "prints path, line, severity, rule and message" do
    assert_equal "t.j2:7: error[S0] unclosed tag", syntax_diagnostic.to_s
  end

  it "prints the column when the rule knows it" do
    assert_equal "t.j2:7:4: error[S0] unclosed tag", syntax_diagnostic(column: 4).to_s
  end

  it "labels warnings as warning" do
    assert_equal "warning", warning_diagnostic.severity_label
    assert_equal "t.j2:7: warning[V1] variable is not lower case", warning_diagnostic.to_s
  end

  it "serialises every field to JSON" do
    payload = JSON.parse(syntax_diagnostic(column: 4).to_json)
    assert_equal "t.j2", payload["path"].as_s
    assert_equal 7, payload["line"].as_i
    assert_equal 4, payload["column"].as_i
    assert_equal "error", payload["severity"].as_s
    assert_equal "S0", payload["rule"].as_s
    assert_equal "jinja-syntax-error", payload["name"].as_s
    assert_equal "unclosed tag", payload["message"].as_s
  end

  it "omits the column from JSON when it is unknown" do
    assert_nil JSON.parse(syntax_diagnostic.to_json)["column"]?
  end

  it "sorts by path, then line, then column, then rule" do
    first = syntax_diagnostic
    second = syntax_diagnostic(column: 2)
    third = warning_diagnostic
    later_line = warning_diagnostic(line: 99)
    other_file = warning_diagnostic(path: "u.j2")

    sorted = [other_file, later_line, third, second, first].sort_by!(&.sort_key)
    assert_equal [
      syntax_diagnostic.sort_key,
      warning_diagnostic.sort_key,
      syntax_diagnostic(column: 2).sort_key,
      warning_diagnostic(line: 99).sort_key,
      warning_diagnostic(path: "u.j2").sort_key,
    ], sorted.map(&.sort_key)
  end

  it "copies a diagnostic with another severity" do
    downgraded = syntax_diagnostic(column: 4).with_severity(JinjaLint::Severity::Warning)

    assert_equal JinjaLint::Severity::Warning, downgraded.severity
    assert_equal "t.j2:7:4: warning[S0] unclosed tag", downgraded.to_s
    assert_equal "S0", downgraded.rule_id
    assert_equal "jinja-syntax-error", downgraded.rule_name
  end

  it "compares diagnostics by value" do
    assert_equal syntax_diagnostic, syntax_diagnostic
    refute_equal syntax_diagnostic, syntax_diagnostic(column: 1)
  end
end
