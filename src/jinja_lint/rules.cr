require "./source"
require "./diagnostic"
require "./rule"
require "./rules/syntax_error"
require "./rules/single_space_decorator"
require "./rules/operator_enclosed_by_spaces"
require "./rules/statements_indentation"
require "./rules/statements_single_space"
require "./rules/statements_no_tabs"
require "./rules/statements_delimiter"
require "./rules/single_statement_per_line"
require "./rules/statements_output_delimiter"
require "./rules/variable_lower_case"
require "./rules/variable_format"

module JinjaLint
  # The rule registry. Adding a rule means adding one file under rules/ and one
  # entry to `all`.
  module Rules
    def self.all : Array(Rule)
      [
        SyntaxError.new,
        SingleSpaceDecorator.new,
        OperatorEnclosedBySpaces.new,
        StatementsIndentation.new,
        StatementsSingleSpace.new,
        StatementsNoTabs.new,
        StatementsDelimiter.new,
        SingleStatementPerLine.new,
        StatementsOutputDelimiter.new,
        VariableLowerCase.new,
        VariableFormat.new,
      ] of Rule
    end

    def self.find(id_or_name : String) : Rule?
      all.find { |rule| rule.id == id_or_name || rule.name == id_or_name }
    end
  end
end
