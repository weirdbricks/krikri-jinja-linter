require "../minitest_helper"

describe JinjaLint::Rules do
  it "exposes the implemented rules with stable ids and names" do
    rules = JinjaLint::Rules.all
    assert_equal ["S0", "S1", "S2"], rules.map(&.id)
    assert_equal ["jinja-syntax-error", "operator-enclosed-by-spaces",
                  "jinja-statements-delimiter"], rules.map(&.name)
    rules.each { |rule| refute_empty rule.description }
  end

  it "finds a rule by name as well as by id" do
    assert_instance_of JinjaLint::Rules::SyntaxError, JinjaLint::Rules.find("S0")
    assert_instance_of JinjaLint::Rules::SyntaxError, JinjaLint::Rules.find("jinja-syntax-error")
    assert_instance_of JinjaLint::Rules::OperatorEnclosedBySpaces, JinjaLint::Rules.find("S1")
    assert_instance_of JinjaLint::Rules::StatementsDelimiter, JinjaLint::Rules.find("S2")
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
