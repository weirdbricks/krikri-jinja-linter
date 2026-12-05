require "./source"
require "./disable_directive"
require "./diagnostic"
require "./rule"
require "./rules"

module JinjaLint
  # Runs a fixed set of rules over templates.
  class Linter
    # Extensions picked up when a directory is passed on the command line.
    # Files named explicitly on the command line are always linted, whatever
    # their extension.
    TEMPLATE_EXTENSIONS = %w[.j2 .jinja .jinja2]

    getter rules : Array(Rule)

    def initialize(@rules : Array(Rule) = Rules.all)
    end

    # A template can switch rules off for itself with a `{# j2lint: disable= #}`
    # comment, so the rule set is decided per source.
    def lint(source : Source) : Array(Diagnostic)
      rules_for(source).each_with_object([] of Diagnostic) do |rule, found|
        found.concat(rule.run(source))
      end
    end

    def lint(path : String, text : String) : Array(Diagnostic)
      lint(Source.new(path, text))
    end

    def lint_file(path : String) : Array(Diagnostic)
      lint(Source.new(path, File.read(path)))
    end

    # The rules that lint one source: the configured set minus the ones the
    # template disables.
    def rules_for(source : Source) : Array(Rule)
      disabled = DisableDirective.disabled(source.text)
      @rules.reject { |rule| disabled.includes?(rule.id) || disabled.includes?(rule.name) }
    end

    def self.template?(path : String, extensions : Array(String) = TEMPLATE_EXTENSIONS) : Bool
      extensions.any? { |extension| path.ends_with?(extension) }
    end

    def self.templates_in(directory : String,
                          extensions : Array(String) = TEMPLATE_EXTENSIONS) : Array(String)
      Dir.glob(File.join(directory, "**", "*")).select do |path|
        File.file?(path) && template?(path, extensions)
      end
    end

    # Expands the command line's paths into a de-duplicated, sorted file list.
    def self.expand(paths : Array(String),
                    extensions : Array(String) = TEMPLATE_EXTENSIONS) : Array(String)
      expanded = [] of String
      paths.each do |path|
        if File.directory?(path)
          expanded.concat(templates_in(path, extensions))
        else
          expanded << path
        end
      end
      expanded.uniq.sort!
    end
  end
end
