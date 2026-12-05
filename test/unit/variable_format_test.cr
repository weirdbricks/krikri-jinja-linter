require "../minitest_helper"

describe JinjaLint::Rules::VariableFormat do
  it "accepts snake case variable references" do
    rule = JinjaLint::Rules::VariableFormat.new
    assert_empty rule.run(lint_source("{{ user_name }}"))
    assert_empty rule.run(lint_source("{{ user_name2 }}"))
    assert_empty rule.run(lint_source("{{ a + b }}"))
    assert_empty rule.run(lint_source("{% for item_name in xs %}\n{% endfor %}"))
  end

  it "reports a double underscore, a leading one and a trailing one" do
    rule = JinjaLint::Rules::VariableFormat.new
    assert_equal 1, rule.run(lint_source("{{ user__name }}")).size
    assert_equal 1, rule.run(lint_source("{{ _user }}")).size
    assert_equal 1, rule.run(lint_source("{{ user_ }}")).size
  end

  it "reports the rule identity, severity, position and message" do
    diagnostics = JinjaLint::Rules::VariableFormat.new.run(
      lint_source("{{ user__name }}", "t.j2"))

    assert_equal 1, diagnostics.size
    finding = diagnostics.first
    assert_equal "V2", finding.rule_id
    assert_equal "jinja-variable-format", finding.rule_name
    assert_equal JinjaLint::Severity::Warning, finding.severity
    assert_equal "t.j2", finding.path
    assert_equal 1, finding.line
    assert_equal 4, finding.column
    assert_equal %(variable "user__name" must be snake_case), finding.message
  end

  it "leaves upper case names to the lower case rule" do
    rule = JinjaLint::Rules::VariableFormat.new
    assert_empty rule.run(lint_source("{{ user_Name }}"))
    assert_empty rule.run(lint_source("{{ userName }}"))
  end

  it "does not report names the engine reaches through another value" do
    rule = JinjaLint::Rules::VariableFormat.new
    assert_empty rule.run(lint_source("{{ data._private | myFilter }}"))
    assert_empty rule.run(lint_source("{{ x is DivisibleBy(3) }}"))
  end

  it "reports every badly formatted name" do
    diagnostics = JinjaLint::Rules::VariableFormat.new.run(
      lint_source("{{ first__ + second_ }}"))
    assert_equal 2, diagnostics.size
  end

  it "is named and described" do
    rule = JinjaLint::Rules::VariableFormat.new
    assert_equal "V2", rule.id
    assert_equal "jinja-variable-format", rule.name
    refute_empty rule.description
  end
end
