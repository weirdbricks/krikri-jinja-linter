require "../minitest_helper"

describe JinjaLint::Rules do
  it "exposes S0 with a stable id, name and description" do
    rules = JinjaLint::Rules.all
    assert_equal 1, rules.size
    rule = rules.first
    assert_equal "S0", rule.id
    assert_equal "jinja-syntax-error", rule.name
    refute_empty rule.description
  end

  it "finds a rule by name as well as by id" do
    assert_instance_of JinjaLint::Rules::SyntaxError, JinjaLint::Rules.find("S0")
    assert_instance_of JinjaLint::Rules::SyntaxError, JinjaLint::Rules.find("jinja-syntax-error")
    assert_nil JinjaLint::Rules.find("no-such-rule")
  end

  it "registers each rule once" do
    rules = JinjaLint::Rules.all
    refute_empty rules
    ids = rules.map(&.id)
    names = rules.map(&.name)
    assert_equal rules.size, ids.uniq.size
    assert_equal rules.size, names.uniq.size
  end

  it "returns a fresh rule list each call" do
    first = JinjaLint::Rules.all
    second = JinjaLint::Rules.all
    assert_equal first.size, second.size
    refute_same first, second
  end
end
