require "../minitest_helper"

describe JinjaLint::Rules::StatementsIndentation do
  it "accepts closing tags that line up with their opener" do
    rule = JinjaLint::Rules::StatementsIndentation.new
    assert_empty rule.run(lint_source("{% for item in items %}\n    {{ item }}\n{% endfor %}"))
    assert_empty rule.run(lint_source("{% if a %}\n  {% if b %}\n  {% endif %}\n{% endif %}"))
    assert_empty rule.run(lint_source("{% macro badge(name) -%}\n  {{ name }}\n{%- endmacro %}"))
  end

  it "accepts mid-block tags that line up with their opener" do
    rule = JinjaLint::Rules::StatementsIndentation.new
    assert_empty rule.run(lint_source("{% if a %}\n  x\n{% elif b %}\n  y\n{% else %}\n  z\n{% endif %}"))
    assert_empty rule.run(lint_source("{% for x in xs %}\n  {{ x }}\n{% else %}\n  none\n{% endfor %}"))
    assert_empty rule.run(lint_source("{% trans count=n %}\n  one\n{% pluralize %}\n  many\n{% endtrans %}"))
  end

  it "reports a closing tag that does not line up" do
    diagnostics = JinjaLint::Rules::StatementsIndentation.new.run(
      lint_source("{% for item in items %}\n  {{ item }}\n  {% endfor %}", "t.j2"))

    assert_equal 1, diagnostics.size
    finding = diagnostics.first
    assert_equal "S3", finding.rule_id
    assert_equal "jinja-statements-indentation", finding.rule_name
    assert_equal JinjaLint::Severity::Warning, finding.severity
    assert_equal "t.j2", finding.path
    assert_equal 3, finding.line
    assert_equal 3, finding.column
    assert_equal %("endfor" must line up with "for" (expected column 1, found 3)), finding.message
  end

  it "reports a mid-block tag that does not line up" do
    diagnostics = JinjaLint::Rules::StatementsIndentation.new.run(
      lint_source("{% if a %}\n  x\n  {% else %}\n  y\n{% endif %}"))
    assert_equal 1, diagnostics.size
    assert_equal 3, diagnostics.first.column
    assert_includes diagnostics.first.message, %("else" must line up with "if")
  end

  it "reports a pluralize tag that does not line up with its trans block" do
    diagnostics = JinjaLint::Rules::StatementsIndentation.new.run(
      lint_source("{% trans count=n %}\n  one\n  {% pluralize %}\n  many\n{% endtrans %}"))
    assert_equal 1, diagnostics.size
    assert_equal 3, diagnostics.first.column
    assert_includes diagnostics.first.message, %("pluralize" must line up with "trans")
  end

  it "ignores tags that do not own their line" do
    rule = JinjaLint::Rules::StatementsIndentation.new
    assert_empty rule.run(lint_source("{% if a %}{% endif %}"))
    assert_empty rule.run(lint_source("{% if a %}x{% endif %}"))
  end

  it "leaves tab indentation to the tabs rule" do
    rule = JinjaLint::Rules::StatementsIndentation.new
    assert_empty rule.run(lint_source("\t{% if a %}\n\t{% endif %}"))
  end

  it "leaves mismatched blocks to the syntax rule" do
    rule = JinjaLint::Rules::StatementsIndentation.new
    assert_empty rule.run(lint_source("{% endfor %}"))
    assert_empty rule.run(lint_source("{% if a %}\n  {% for x in xs %}\n{% endif %}"))
  end

  it "does not treat an assignment as a block opener" do
    rule = JinjaLint::Rules::StatementsIndentation.new
    assert_empty rule.run(lint_source("{% set a = 1 %}\n  {% endset %}"))
    assert_empty rule.run(lint_source("{% set ns.x = 1 %}\n  {% endset %}"))
  end

  it "accepts a spaceless block that lines up with its endspaceless" do
    rule = JinjaLint::Rules::StatementsIndentation.new
    assert_empty rule.run(lint_source("{% spaceless %}\n  <p>x</p>\n{% endspaceless %}"))
  end

  it "reports an endspaceless that does not line up" do
    diagnostics = JinjaLint::Rules::StatementsIndentation.new.run(
      lint_source("{% spaceless %}\n  <p>x</p>\n  {% endspaceless %}"))

    assert_equal 1, diagnostics.size
    assert_includes diagnostics.first.message, %("endspaceless" must line up with "spaceless")
  end

  it "accepts a set block that lines up with its endset" do
    rule = JinjaLint::Rules::StatementsIndentation.new
    assert_empty rule.run(lint_source("{% set body %}\n  hello\n{% endset %}"))
  end

  it "is named and described" do
    rule = JinjaLint::Rules::StatementsIndentation.new
    assert_equal "S3", rule.id
    assert_equal "jinja-statements-indentation", rule.name
    refute_empty rule.description
  end
end
