require "./source"
require "./diagnostic"
require "./rule"
require "./rules/syntax_error"
require "./rules/operator_enclosed_by_spaces"
require "./rules/statements_delimiter"

module JinjaLint
  # The rule registry. Adding a rule means adding one file under rules/ and one
  # entry to `all`.
  module Rules
    def self.all : Array(Rule)
      [SyntaxError.new, OperatorEnclosedBySpaces.new, StatementsDelimiter.new] of Rule
    end

    def self.find(id_or_name : String) : Rule?
      all.find { |rule| rule.id == id_or_name || rule.name == id_or_name }
    end
  end
end
