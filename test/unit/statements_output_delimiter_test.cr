require "../minitest_helper"

describe JinjaLint::Rules::StatementsOutputDelimiter do
  it "accepts statements in statement delimiters and variables in expressions" do
    rule = JinjaLint::Rules::StatementsOutputDelimiter.new
    assert_empty rule.run(lint_source("{% for x in xs %}\n  {{ x }}\n{% endfor %}"))
    assert_empty rule.run(lint_source("{% set title = 'x' %}\n{{ title }}"))
    assert_empty rule.run(lint_source("{{ user.name | default('anon') }}"))
    assert_empty rule.run(lint_source("{{ endforx }}"))
    assert_empty rule.run(lint_source("{# {{ endfor }} in a comment is text #}"))
    assert_empty rule.run(lint_source("{% spaceless %}\n  <p>{{ x }}</p>\n{% endspaceless %}"))
    assert_empty rule.run(lint_source("{% trans count=n %}\n  one\n{% pluralize %}\n  many\n{% endtrans %}"))
  end

  it "reports a block keyword inside expression delimiters" do
    diagnostics = JinjaLint::Rules::StatementsOutputDelimiter.new.run(
      lint_source("{{ endfor }}", "t.j2"))

    assert_equal 1, diagnostics.size
    diagnostic = diagnostics.first
    assert_equal "S8", diagnostic.rule_id
    assert_equal "jinja-statements-output-delimiter", diagnostic.rule_name
    assert_equal JinjaLint::Severity::Warning, diagnostic.severity
    assert_equal "t.j2", diagnostic.path
    assert_equal 1, diagnostic.line
    assert_equal 4, diagnostic.column
    assert_equal %(statement keyword "endfor" must use {% %} delimiters), diagnostic.message
  end

  it "reports a tag opener inside expression delimiters" do
    diagnostics = JinjaLint::Rules::StatementsOutputDelimiter.new.run(
      lint_source("{% if a %}\n  {{ block }}\n{% endif %}"))
    assert_equal 1, diagnostics.size
    assert_equal 2, diagnostics.first.line
    assert_includes diagnostics.first.message, "block"
  end

  it "reports a spaceless block keyword inside expression delimiters" do
    diagnostics = JinjaLint::Rules::StatementsOutputDelimiter.new.run(
      lint_source("{{ spaceless }}\n{{ endspaceless }}"))

    assert_equal 2, diagnostics.size
    assert_includes diagnostics.first.message, "spaceless"
    assert_includes diagnostics.last.message, "endspaceless"
  end

  it "reports an i18n keyword inside expression delimiters" do
    diagnostics = JinjaLint::Rules::StatementsOutputDelimiter.new.run(
      lint_source("{{ trans }}\n{{ pluralize }}\n{{ endtrans }}"))

    assert_equal 3, diagnostics.size
    assert_includes diagnostics.first.message, "trans"
    assert_includes diagnostics[1].message, "pluralize"
    assert_includes diagnostics.last.message, "endtrans"
  end

  it "reports one finding per offending tag" do
    diagnostics = JinjaLint::Rules::StatementsOutputDelimiter.new.run(
      lint_source("{{ set }}\n{{ endif }}"))
    assert_equal 2, diagnostics.size
  end

  it "is named and described" do
    rule = JinjaLint::Rules::StatementsOutputDelimiter.new
    assert_equal "S8", rule.id
    assert_equal "jinja-statements-output-delimiter", rule.name
    refute_empty rule.description
  end
end
