require "../minitest_helper"

describe JinjaLint::Rules::OperatorEnclosedBySpaces do
  it "accepts operators with space on both sides" do
    rule = JinjaLint::Rules::OperatorEnclosedBySpaces.new
    assert_empty rule.run(lint_source("{{ a + b }}"))
    assert_empty rule.run(lint_source("{{ count >= 1 }}"))
    assert_empty rule.run(lint_source("{{ title | upper }}"))
    assert_empty rule.run(lint_source("{{ 'a' ~ 'b' }}"))
    assert_empty rule.run(lint_source("{% if a == b and c != d %}\n  x\n{% endif %}"))
    assert_empty rule.run(lint_source("{{ rows[1:] }}"))
  end

  it "accepts unary and splat positions" do
    rule = JinjaLint::Rules::OperatorEnclosedBySpaces.new
    assert_empty rule.run(lint_source("{{ -1 }}"))
    assert_empty rule.run(lint_source("{{ +1 }}"))
    assert_empty rule.run(lint_source("{{ x * -1 }}"))
    assert_empty rule.run(lint_source("{{ x == -1 }}"))
    assert_empty rule.run(lint_source("{{ a if b else -1 }}"))
    assert_empty rule.run(lint_source("{{ f(*args, **kwargs) }}"))
  end

  it "ignores operators inside strings and comments" do
    rule = JinjaLint::Rules::OperatorEnclosedBySpaces.new
    assert_empty rule.run(lint_source(%({{ "a+b" }})))
    assert_empty rule.run(lint_source("{{ 'x|y' }}"))
    assert_empty rule.run(lint_source("{# no spaces around a+b here #}"))
  end

  it "reports an unspaced filter with its position" do
    diagnostics = JinjaLint::Rules::OperatorEnclosedBySpaces.new.run(
      lint_source("{{ name|upper }}", "t.j2"))

    assert_equal 1, diagnostics.size
    diagnostic = diagnostics.first
    assert_equal "S2", diagnostic.rule_id
    assert_equal "operator-enclosed-by-spaces", diagnostic.rule_name
    assert_equal JinjaLint::Severity::Warning, diagnostic.severity
    assert_equal "t.j2", diagnostic.path
    assert_equal 1, diagnostic.line
    assert_equal 8, diagnostic.column
    assert_equal %(operator "|" must be enclosed by spaces), diagnostic.message
  end

  it "reports every unspaced operator in a tag" do
    diagnostics = JinjaLint::Rules::OperatorEnclosedBySpaces.new.run(
      lint_source("{{ a+b*c }}"))
    assert_equal 2, diagnostics.size
    messages = diagnostics.map(&.message)
    assert_includes messages, %(operator "+" must be enclosed by spaces)
    assert_includes messages, %(operator "*" must be enclosed by spaces)
  end

  it "reports an unspaced comparison inside a statement" do
    diagnostics = JinjaLint::Rules::OperatorEnclosedBySpaces.new.run(
      lint_source("{% if count>=1 %}\n  ok\n{% endif %}"))

    assert_equal 1, diagnostics.size
    assert_equal 1, diagnostics.first.line
    assert_equal 12, diagnostics.first.column
    assert_includes diagnostics.first.message, ">="
  end

  it "reports a missing space on one side only" do
    rule = JinjaLint::Rules::OperatorEnclosedBySpaces.new
    assert_equal 1, rule.run(lint_source("{{ a +b }}")).size
    assert_equal 1, rule.run(lint_source("{{ a+ b }}")).size
  end

  it "reports the line of a multiline template" do
    diagnostics = JinjaLint::Rules::OperatorEnclosedBySpaces.new.run(
      lint_source("line one\nline two\n{{ a+b }}"))
    assert_equal 3, diagnostics.first.line
  end

  it "is named and described" do
    rule = JinjaLint::Rules::OperatorEnclosedBySpaces.new
    assert_equal "S2", rule.id
    assert_equal "operator-enclosed-by-spaces", rule.name
    refute_empty rule.description
  end
end
