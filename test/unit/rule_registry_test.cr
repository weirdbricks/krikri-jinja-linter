require "../minitest_helper"

describe JinjaLint::Rules do
  it "exposes the implemented rules with stable ids and names" do
    rules = JinjaLint::Rules.all
    assert_equal ["S0", "S1", "S2", "S3", "S4", "S5", "S6", "S7", "S8", "V1", "V2"],
      rules.map(&.id)
    assert_equal ["jinja-syntax-error", "single-space-decorator",
                  "operator-enclosed-by-spaces", "jinja-statements-indentation",
                  "jinja-statements-single-space", "jinja-statements-no-tabs",
                  "jinja-statements-delimiter", "single-statement-per-line",
                  "jinja-statements-output-delimiter", "jinja-variable-lower-case",
                  "jinja-variable-format"], rules.map(&.name)
    rules.each { |rule| refute_empty rule.description }
  end

  it "finds a rule by name as well as by id" do
    assert_instance_of JinjaLint::Rules::SyntaxError, JinjaLint::Rules.find("S0")
    assert_instance_of JinjaLint::Rules::SyntaxError, JinjaLint::Rules.find("jinja-syntax-error")
    assert_instance_of JinjaLint::Rules::SingleSpaceDecorator, JinjaLint::Rules.find("S1")
    assert_instance_of JinjaLint::Rules::OperatorEnclosedBySpaces, JinjaLint::Rules.find("S2")
    assert_instance_of JinjaLint::Rules::StatementsIndentation, JinjaLint::Rules.find("S3")
    assert_instance_of JinjaLint::Rules::StatementsSingleSpace, JinjaLint::Rules.find("S4")
    assert_instance_of JinjaLint::Rules::StatementsNoTabs, JinjaLint::Rules.find("S5")
    assert_instance_of JinjaLint::Rules::StatementsDelimiter, JinjaLint::Rules.find("S6")
    assert_instance_of JinjaLint::Rules::SingleStatementPerLine, JinjaLint::Rules.find("S7")
    assert_instance_of JinjaLint::Rules::StatementsOutputDelimiter, JinjaLint::Rules.find("S8")
    assert_instance_of JinjaLint::Rules::VariableLowerCase, JinjaLint::Rules.find("V1")
    assert_instance_of JinjaLint::Rules::VariableFormat, JinjaLint::Rules.find("V2")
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
