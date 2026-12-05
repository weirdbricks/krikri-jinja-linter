require "./source"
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

    def lint(source : Source) : Array(Diagnostic)
      found = [] of Diagnostic
      @rules.each { |rule| found.concat(rule.run(source)) }
      found
    end

    def lint(path : String, text : String) : Array(Diagnostic)
      lint(Source.new(path, text))
    end

    def lint_file(path : String) : Array(Diagnostic)
      lint(Source.new(path, File.read(path)))
    end

    def self.template?(path : String) : Bool
      TEMPLATE_EXTENSIONS.any? { |extension| path.ends_with?(extension) }
    end

    def self.templates_in(directory : String) : Array(String)
      Dir.glob(File.join(directory, "**", "*")).select do |path|
        File.file?(path) && template?(path)
      end
    end

    # Expands the command line's paths into a de-duplicated, sorted file list.
    def self.expand(paths : Array(String)) : Array(String)
      expanded = [] of String
      paths.each do |path|
        if File.directory?(path)
          expanded.concat(templates_in(path))
        else
          expanded << path
        end
      end
      expanded.uniq.sort!
    end
  end
end
