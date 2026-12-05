require "../minitest_helper"

describe JinjaLint::Rules::StatementsDelimiter do
  it "accepts statements that use plain delimiters" do
    rule = JinjaLint::Rules::StatementsDelimiter.new
    assert_empty rule.run(lint_source("{% if x %}\n  ok\n{% endif %}"))
    assert_empty rule.run(lint_source("{% set title = 'x' %}"))
  end

  it "accepts trim markers on expressions" do
    rule = JinjaLint::Rules::StatementsDelimiter.new
    assert_empty rule.run(lint_source("{{- name -}}"))
  end

  it "reports a trim marker on a statement opener" do
    diagnostics = JinjaLint::Rules::StatementsDelimiter.new.run(
      lint_source("{%- if x %}\n  ok\n{% endif %}", "t.j2"))

    assert_equal 1, diagnostics.size
    finding = diagnostics.first
    assert_equal "S6", finding.rule_id
    assert_equal "jinja-statements-delimiter", finding.rule_name
    assert_equal JinjaLint::Severity::Warning, finding.severity
    assert_equal "t.j2", finding.path
    assert_equal 1, finding.line
    assert_equal 1, finding.column
    assert_includes finding.message, "whitespace-trim marker"
  end

  it "reports a trim marker on a statement closer" do
    diagnostics = JinjaLint::Rules::StatementsDelimiter.new.run(
      lint_source("{% if x %}\n  ok\n{% endif -%}"))
    assert_equal 1, diagnostics.size
    assert_equal 3, diagnostics.first.line
  end

  it "reports a plus marker on a statement opener" do
    diagnostics = JinjaLint::Rules::StatementsDelimiter.new.run(
      lint_source("{%+ if x %}\n  ok\n{% endif %}"))
    assert_equal 1, diagnostics.size
    assert_equal 1, diagnostics.first.line
  end

  it "reports a statement with a marker at both ends once" do
    diagnostics = JinjaLint::Rules::StatementsDelimiter.new.run(
      lint_source("{%- if x -%}\n  ok\n{% endif %}"))
    assert_equal 1, diagnostics.size
  end

  it "ignores statement text a raw block copies verbatim" do
    rule = JinjaLint::Rules::StatementsDelimiter.new
    assert_empty rule.run(lint_source("{% raw %}\n{%- if x -%}\n{% endraw %}"))
  end

  it "is named and described for trim markers" do
    rule = JinjaLint::Rules::StatementsDelimiter.new
    assert_equal "S6", rule.id
    assert_equal "jinja-statements-delimiter", rule.name
    refute_empty rule.description
  end
end
