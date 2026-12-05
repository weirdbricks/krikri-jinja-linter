require "../minitest_helper"

describe JinjaLint::Rules::SyntaxError do
  it "accepts a valid template" do
    assert_empty JinjaLint::Rules::SyntaxError.new.run(
      JinjaLint::Source.new("ok.j2", "{% for u in users %}{{ u.name }}{% endfor %}"))
  end

  it "accepts empty and whitespace-only templates" do
    rule = JinjaLint::Rules::SyntaxError.new
    assert_empty rule.run(JinjaLint::Source.new("empty.j2", ""))
    assert_empty rule.run(JinjaLint::Source.new("blank.j2", "\n\n"))
  end

  it "reports an unclosed variable tag on its own line" do
    diagnostics = JinjaLint::Rules::SyntaxError.new.run(
      JinjaLint::Source.new("broken.j2", "first line\n{{ name"))

    assert_equal 1, diagnostics.size
    diagnostic = diagnostics.first
    assert_equal "S0", diagnostic.rule_id
    assert_equal "jinja-syntax-error", diagnostic.rule_name
    assert_equal JinjaLint::Severity::Error, diagnostic.severity
    assert_equal "broken.j2", diagnostic.path
    assert_equal 2, diagnostic.line
    assert_nil diagnostic.column
    assert_includes diagnostic.message, "unclosed"
  end

  it "reports an unclosed block at the opening tag's line" do
    diagnostics = JinjaLint::Rules::SyntaxError.new.run(
      JinjaLint::Source.new("broken.j2", "{% if x %}\nhello"))

    assert_equal 1, diagnostics.size
    assert_equal 1, diagnostics.first.line
    assert_includes diagnostics.first.message, "unexpected end of template"
  end

  it "reports an unknown tag" do
    diagnostics = JinjaLint::Rules::SyntaxError.new.run(
      JinjaLint::Source.new("broken.j2", "{% endfor %}"))

    assert_equal 1, diagnostics.size
    assert_equal 1, diagnostics.first.line
    assert_includes diagnostics.first.message, "unknown tag"
  end

  it "reports an unclosed comment" do
    diagnostics = JinjaLint::Rules::SyntaxError.new.run(
      JinjaLint::Source.new("broken.j2", "text\n{# never closed"))

    assert_equal 1, diagnostics.size
    assert_equal 2, diagnostics.first.line
    assert_includes diagnostics.first.message, "unclosed"
  end

  it "reports an incomplete expression" do
    diagnostics = JinjaLint::Rules::SyntaxError.new.run(
      JinjaLint::Source.new("broken.j2", "{{ 1 + }}"))

    assert_equal 1, diagnostics.size
    assert_equal 1, diagnostics.first.line
    assert_match(/unexpected/, diagnostics.first.message)
  end

  it "reports the line of a failure after CRLF line endings" do
    diagnostics = JinjaLint::Rules::SyntaxError.new.run(
      JinjaLint::Source.new("broken.j2", "a\r\nb\r\n{{ name"))

    assert_equal 1, diagnostics.size
    assert_equal 3, diagnostics.first.line
  end

  it "accepts spaceless and debug tags" do
    rule = JinjaLint::Rules::SyntaxError.new
    assert_empty rule.run(JinjaLint::Source.new("spaceless.j2",
      "{% spaceless %}\n<p>{{ name }}</p>\n{% endspaceless %}"))
    assert_empty rule.run(JinjaLint::Source.new("debug.j2", "{% debug %}"))
  end

  it "accepts the i18n trans tags" do
    rule = JinjaLint::Rules::SyntaxError.new
    assert_empty rule.run(JinjaLint::Source.new("i18n.j2",
      "{% trans %}hello{% endtrans %}"))
    assert_empty rule.run(JinjaLint::Source.new("i18n.j2",
      "{% trans user=user %}hello {{ user }}{% endtrans %}"))
    assert_empty rule.run(JinjaLint::Source.new("i18n.j2",
      "{% trans count=items %}\none{% pluralize %}\nmany{% endtrans %}"))
    assert_empty rule.run(JinjaLint::Source.new("i18n.j2",
      "{% trans trimmed %}hello{% endtrans %}"))
    assert_empty rule.run(JinjaLint::Source.new("i18n.j2",
      "{%- trans notrimmed -%}hello{%- endtrans -%}"))
  end

  it "reports a pluralize or endtrans outside a trans block" do
    rule = JinjaLint::Rules::SyntaxError.new
    %w[pluralize endtrans].each do |tag|
      diagnostics = rule.run(JinjaLint::Source.new("i18n.j2", "{% #{tag} %}"))

      assert_equal 1, diagnostics.size
      assert_equal 1, diagnostics.first.line
      assert_includes diagnostics.first.message, "unknown tag"
    end
  end

  it "is named and described" do
    rule = JinjaLint::Rules::SyntaxError.new
    assert_equal "S0", rule.id
    assert_equal "jinja-syntax-error", rule.name
    refute_empty rule.description
  end
end
