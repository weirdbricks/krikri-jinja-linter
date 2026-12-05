require "../minitest_helper"

describe JinjaLint::DisableDirective do
  it "reads no directives from a template without a comment" do
    assert_empty JinjaLint::DisableDirective.disabled("{{ name }}")
    assert_empty JinjaLint::DisableDirective.disabled("{# a plain comment #}")
  end

  it "reads a rule ID from a disable comment" do
    assert_equal ["S6"], JinjaLint::DisableDirective.disabled("{# j2lint: disable=S6 #}\n{{ x }}")
  end

  it "reads a rule name from a disable comment" do
    assert_equal ["jinja-statements-no-tabs"],
      JinjaLint::DisableDirective.disabled("{# j2lint: disable=jinja-statements-no-tabs #}")
  end

  it "reads a comma separated list from one directive" do
    assert_equal ["S1", "S2"],
      JinjaLint::DisableDirective.disabled("{# j2lint: disable=S1,S2 #}")
  end

  it "reads several directives from one comment" do
    assert_equal ["S1", "V1"],
      JinjaLint::DisableDirective.disabled("{# j2lint: disable=S1 j2lint: disable=V1 #}")
  end

  it "applies a directive wherever the comment sits" do
    assert_equal ["S2"],
      JinjaLint::DisableDirective.disabled("{{ a+b }}\n{# j2lint: disable=S2 #}\n{{ c+d }}")
  end

  it "turns the named rule off for that template only" do
    linter = JinjaLint::Linter.new
    disabled = "{# j2lint: disable=S2 #}\n{{ a+b }}"
    assert_empty linter.lint("a.j2", disabled)
    assert_equal 1, linter.lint("b.j2", "{{ a+b }}").size
  end

  it "leaves the other rules running" do
    diagnostics = JinjaLint::Linter.new.lint("a.j2", "{# j2lint: disable=S6 #}\n{{ a+b }}")
    assert_equal 1, diagnostics.size
    assert_equal "S2", diagnostics.first.rule_id
  end
end
