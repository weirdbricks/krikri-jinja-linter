require "json"
require "krikri-jinja/krikri_jinja"

require "./jinja_lint/source"
require "./jinja_lint/segment"
require "./jinja_lint/decorator_space"
require "./jinja_lint/identifier"
require "./jinja_lint/diagnostic"
require "./jinja_lint/rule"
require "./jinja_lint/rules"
require "./jinja_lint/linter"
require "./jinja_lint/cli"

# A static linter for Jinja2 templates, built on the krikri-jinja engine.
#
# The rule set is inspired by aristanetworks/j2lint, but the rule behavior,
# output format, configuration and exit codes are this project's own. See
# README.md for usage and the current status.
module JinjaLint
  VERSION = "0.2.0"
end
