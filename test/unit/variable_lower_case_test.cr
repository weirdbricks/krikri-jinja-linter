require "../minitest_helper"

describe JinjaLint::Rules::VariableLowerCase do
  it "accepts lower case variable references" do
    rule = JinjaLint::Rules::VariableLowerCase.new
    assert_empty rule.run(lint_source("{{ user_name }}"))
    assert_empty rule.run(lint_source("{{ user.name | toJson }}"))
    assert_empty rule.run(lint_source("{{ total + 1 if total else None }}"))
    assert_empty rule.run(lint_source("{% for itemName in xs %}\n{% endfor %}"))
    assert_empty rule.run(lint_source("{# userName in a comment is prose #}"))
  end

  it "reports a camel case variable" do
    diagnostics = JinjaLint::Rules::VariableLowerCase.new.run(
      lint_source("{{ userName }}", "t.j2"))

    assert_equal 1, diagnostics.size
    finding = diagnostics.first
    assert_equal "V1", finding.rule_id
    assert_equal "jinja-variable-lower-case", finding.rule_name
    assert_equal JinjaLint::Severity::Warning, finding.severity
    assert_equal "t.j2", finding.path
    assert_equal 1, finding.line
    assert_equal 4, finding.column
    assert_equal %(variable "userName" must be lower case), finding.message
  end

  it "reports every upper case variable in an expression" do
    diagnostics = JinjaLint::Rules::VariableLowerCase.new.run(
      lint_source("{{ First + secondName }}"))
    assert_equal 2, diagnostics.size
    assert_equal [4, 12], diagnostics.map(&.column)
  end

  it "does not report names the engine reaches through another value" do
    rule = JinjaLint::Rules::VariableLowerCase.new
    assert_empty rule.run(lint_source("{{ user.firstName | toJson(Default=1) }}"))
    assert_empty rule.run(lint_source("{{ {'Key': 1} }}"))
    assert_empty rule.run(lint_source("{{ x is DivisibleBy(3) }}"))
  end

  it "reports the line of a multiline template" do
    diagnostics = JinjaLint::Rules::VariableLowerCase.new.run(
      lint_source("line one\nline two\n{{ userName }}"))
    assert_equal 3, diagnostics.first.line
  end

  it "is named and described" do
    rule = JinjaLint::Rules::VariableLowerCase.new
    assert_equal "V1", rule.id
    assert_equal "jinja-variable-lower-case", rule.name
    refute_empty rule.description
  end
end
