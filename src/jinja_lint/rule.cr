module JinjaLint
  # A lint rule. Implementations live under src/jinja_lint/rules/ and are
  # registered in JinjaLint::Rules.all.
  abstract class Rule
    # Stable short identifier printed in diagnostics, e.g. "S0".
    abstract def id : String

    # Stable machine-readable name, e.g. "jinja-syntax-error".
    abstract def name : String

    # One line describing what the rule checks.
    abstract def description : String

    # Returns the findings for one template. Must not mutate the source.
    abstract def run(source : Source) : Array(Diagnostic)
  end
end
