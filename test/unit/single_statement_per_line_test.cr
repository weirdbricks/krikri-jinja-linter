require "../minitest_helper"

describe JinjaLint::Rules::SingleStatementPerLine do
  it "accepts one statement per line" do
    rule = JinjaLint::Rules::SingleStatementPerLine.new
    assert_empty rule.run(lint_source("{% if a %}\n  x\n{% endif %}"))
  end

  it "accepts several expressions on one line" do
    rule = JinjaLint::Rules::SingleStatementPerLine.new
    assert_empty rule.run(lint_source("{{ a }} and {{ b }}"))
  end

  it "reports the second statement on a line" do
    diagnostics = JinjaLint::Rules::SingleStatementPerLine.new.run(
      lint_source("{% set a = 1 %}{% set b = 2 %}", "t.j2"))

    assert_equal 1, diagnostics.size
    finding = diagnostics.first
    assert_equal "S7", finding.rule_id
    assert_equal "single-statement-per-line", finding.rule_name
    assert_equal JinjaLint::Severity::Warning, finding.severity
    assert_equal "t.j2", finding.path
    assert_equal 1, finding.line
    assert_equal 16, finding.column
    assert_equal "only one jinja statement is allowed per line", finding.message
  end

  it "reports every extra statement on a line" do
    diagnostics = JinjaLint::Rules::SingleStatementPerLine.new.run(
      lint_source("{% if a %}{% elif b %}{% endif %}"))
    assert_equal 2, diagnostics.size
    assert_equal [11, 23], diagnostics.map(&.column)
  end

  it "counts each line on its own" do
    diagnostics = JinjaLint::Rules::SingleStatementPerLine.new.run(
      lint_source("{% set a = 1 %}\n{% set b = 2 %}"))
    assert_empty diagnostics
  end

  it "is named and described" do
    rule = JinjaLint::Rules::SingleStatementPerLine.new
    assert_equal "S7", rule.id
    assert_equal "single-statement-per-line", rule.name
    refute_empty rule.description
  end
end
