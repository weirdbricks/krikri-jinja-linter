require "../minitest_helper"

describe JinjaLint::Rules::StatementsSingleSpace do
  it "accepts statements with a single space inside the delimiters" do
    rule = JinjaLint::Rules::StatementsSingleSpace.new
    assert_empty rule.run(lint_source("{% if x %}\n  ok\n{% endif %}"))
    assert_empty rule.run(lint_source("{%- if x -%}\n  ok\n{%- endif %}"))
    assert_empty rule.run(lint_source("{% set title = 'x' %}"))
  end

  it "leaves expressions and comments to the other rules" do
    rule = JinjaLint::Rules::StatementsSingleSpace.new
    assert_empty rule.run(lint_source("{{if x}}"))
    assert_empty rule.run(lint_source("{#  a comment is prose  #}"))
  end

  it "reports a statement with no spaces or with doubled spaces" do
    rule = JinjaLint::Rules::StatementsSingleSpace.new
    assert_equal 2, rule.run(lint_source("{%if x%}")).size
    assert_equal 2, rule.run(lint_source("{%  if x  %}")).size
  end

  it "reports a statement with a space on one side only" do
    rule = JinjaLint::Rules::StatementsSingleSpace.new
    assert_equal 1, rule.run(lint_source("{% if x%}")).size
    assert_equal 1, rule.run(lint_source("{%if x %}")).size
  end

  it "reports the rule identity, severity and both columns" do
    diagnostics = JinjaLint::Rules::StatementsSingleSpace.new.run(
      lint_source("{%if x%}", "t.j2"))

    assert_equal 2, diagnostics.size
    first = diagnostics.first
    assert_equal "S3", first.rule_id
    assert_equal "jinja-statements-single-space", first.rule_name
    assert_equal JinjaLint::Severity::Warning, first.severity
    assert_equal "t.j2", first.path
    assert_equal 1, first.line
    assert_equal 3, first.column
    assert_equal "a jinja statement must be enclosed by a single space", first.message
    assert_equal 7, diagnostics.last.column
  end

  it "reports the line of a multiline template" do
    diagnostics = JinjaLint::Rules::StatementsSingleSpace.new.run(
      lint_source("line one\nline two\n{%if x%}"))
    assert_equal 3, diagnostics.first.line
  end

  it "is named and described" do
    rule = JinjaLint::Rules::StatementsSingleSpace.new
    assert_equal "S3", rule.id
    assert_equal "jinja-statements-single-space", rule.name
    refute_empty rule.description
  end
end
