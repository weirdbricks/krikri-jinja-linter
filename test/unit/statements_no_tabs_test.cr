require "../minitest_helper"

describe JinjaLint::Rules::StatementsNoTabs do
  it "accepts space indentation" do
    rule = JinjaLint::Rules::StatementsNoTabs.new
    assert_empty rule.run(lint_source("{% if x %}\n    {{ x }}\n{% endif %}"))
    assert_empty rule.run(lint_source("{{ name }}"))
  end

  it "reports a tab used to indent a jinja line" do
    diagnostics = JinjaLint::Rules::StatementsNoTabs.new.run(
      lint_source("\t{{ name }}", "t.j2"))

    assert_equal 1, diagnostics.size
    finding = diagnostics.first
    assert_equal "S5", finding.rule_id
    assert_equal "jinja-statements-no-tabs", finding.rule_name
    assert_equal JinjaLint::Severity::Warning, finding.severity
    assert_equal "t.j2", finding.path
    assert_equal 1, finding.line
    assert_equal 1, finding.column
    assert_equal "jinja constructs must not use tabs", finding.message
  end

  it "reports a tab inside a tag" do
    diagnostics = JinjaLint::Rules::StatementsNoTabs.new.run(
      lint_source("{{ \tname }}"))
    assert_equal 1, diagnostics.size
    assert_equal 4, diagnostics.first.column
  end

  it "reports one finding per line, at the first tab" do
    diagnostics = JinjaLint::Rules::StatementsNoTabs.new.run(
      lint_source("\t\t{{ a }}\n\ttext {{ b }}"))
    assert_equal 2, diagnostics.size
    assert_equal 1, diagnostics.first.column
    assert_equal 2, diagnostics.last.line
  end

  it "ignores tabs in plain text and in comments" do
    rule = JinjaLint::Rules::StatementsNoTabs.new
    assert_empty rule.run(lint_source("text\tbefore a tab"))
    assert_empty rule.run(lint_source("{# a\tcomment #}"))
    assert_empty rule.run(lint_source("\tplain text"))
  end

  it "is named and described" do
    rule = JinjaLint::Rules::StatementsNoTabs.new
    assert_equal "S5", rule.id
    assert_equal "jinja-statements-no-tabs", rule.name
    refute_empty rule.description
  end
end
