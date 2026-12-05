require "../minitest_helper"

describe JinjaLint::Rules::SingleSpaceDecorator do
  it "accepts expressions with a single space inside the braces" do
    rule = JinjaLint::Rules::SingleSpaceDecorator.new
    assert_empty rule.run(lint_source("{{ name }}"))
    assert_empty rule.run(lint_source("{{- name -}}"))
    assert_empty rule.run(lint_source("{{ user.name | default('anon') }}"))
  end

  it "leaves statements and comments to the other rules" do
    rule = JinjaLint::Rules::SingleSpaceDecorator.new
    assert_empty rule.run(lint_source("{%if x%}"))
    assert_empty rule.run(lint_source("{#  a comment is prose  #}"))
  end

  it "reports an expression with no spaces or with doubled spaces" do
    rule = JinjaLint::Rules::SingleSpaceDecorator.new
    assert_equal 2, rule.run(lint_source("{{name}}")).size
    assert_equal 2, rule.run(lint_source("{{  name  }}")).size
  end

  it "reports an expression with a space on one side only" do
    rule = JinjaLint::Rules::SingleSpaceDecorator.new
    assert_equal 1, rule.run(lint_source("{{ name}}")).size
    assert_equal 1, rule.run(lint_source("{{name }}")).size
  end

  it "reports the rule identity, severity and both columns" do
    diagnostics = JinjaLint::Rules::SingleSpaceDecorator.new.run(
      lint_source("{{name}}", "t.j2"))

    assert_equal 2, diagnostics.size
    first = diagnostics.first
    assert_equal "S4", first.rule_id
    assert_equal "single-space-decorator", first.rule_name
    assert_equal JinjaLint::Severity::Warning, first.severity
    assert_equal "t.j2", first.path
    assert_equal 1, first.line
    assert_equal 3, first.column
    assert_equal "a jinja expression must be enclosed by a single space", first.message
    assert_equal 7, diagnostics.last.column
  end

  it "reports every expression on a line" do
    diagnostics = JinjaLint::Rules::SingleSpaceDecorator.new.run(
      lint_source("{{a}} {{b}}"))
    assert_equal 4, diagnostics.size
  end

  it "is named and described" do
    rule = JinjaLint::Rules::SingleSpaceDecorator.new
    assert_equal "S4", rule.id
    assert_equal "single-space-decorator", rule.name
    refute_empty rule.description
  end
end
