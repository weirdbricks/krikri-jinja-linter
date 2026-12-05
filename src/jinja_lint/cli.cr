require "option_parser"

require "./diagnostic"
require "./linter"
require "./rules"

module JinjaLint
  # Command line interface: exit 0 when nothing fires, 1 when at least one rule
  # does, 2 on a usage error.
  class CLI
    EXIT_OK       = 0
    EXIT_FINDINGS = 1
    EXIT_USAGE    = 2

    enum Format
      Text
      Json
    end

    # Parsed command line. A mutable object rather than locals so the option
    # handlers can fill it in (OptionParser captures them as procs, where a
    # non-local return is not allowed).
    class Options
      property format : Format = Format::Text
      property? help = false
      property? version = false
      property? list_rules = false
      property? usage_error = false
      property paths = [] of String
    end

    def self.run(argv : Array(String), output : IO = STDOUT, error_io : IO = STDERR) : Int32
      new(output, error_io).run(argv)
    end

    def initialize(@output : IO, @error_io : IO)
    end

    def run(argv : Array(String)) : Int32
      parser, options = parse(argv)

      if options.help?
        @output.puts parser
        return EXIT_OK
      end
      return EXIT_OK if print_version(options)
      return EXIT_USAGE if options.usage_error?
      return list_rules if options.list_rules?
      return EXIT_USAGE unless valid_paths?(options.paths)

      templates = Linter.expand(options.paths)
      report(lint(templates), templates.size, options.format)
    end

    private def lint(templates : Array(String)) : Array(Diagnostic)
      linter = Linter.new
      diagnostics = [] of Diagnostic
      templates.each { |path| diagnostics.concat(linter.lint_file(path)) }
      diagnostics.sort_by!(&.sort_key)
    end

    private def report(diagnostics : Array(Diagnostic), template_count : Int32, format : Format) : Int32
      if format.json?
        @output.puts diagnostics.to_json
      else
        diagnostics.each { |diagnostic| @output.puts diagnostic }
        unless diagnostics.empty?
          @output.puts "#{diagnostics.size} problem(s) in #{template_count} template(s)"
        end
      end
      diagnostics.empty? ? EXIT_OK : EXIT_FINDINGS
    end

    private def print_version(options : Options) : Bool
      return false unless options.version?
      @output.puts "jinja-lint #{VERSION}"
      true
    end

    private def list_rules : Int32
      Rules.all.each do |rule|
        @output.puts "#{rule.id}\t#{rule.name}\t#{rule.description}"
      end
      EXIT_OK
    end

    private def valid_paths?(paths : Array(String)) : Bool
      if paths.empty?
        @error_io.puts "jinja-lint: no paths given (try --help)"
        return false
      end
      missing = paths.reject { |path| File.exists?(path) }
      missing.each { |path| @error_io.puts "jinja-lint: no such file or directory: #{path}" }
      missing.empty?
    end

    private def parse(argv : Array(String)) : {OptionParser, Options}
      options = Options.new
      parser = OptionParser.new
      parser.banner = "Usage: jinja-lint [options] PATH..."
      parser.on("-f FORMAT", "--format=FORMAT", "Output format: text (default) or json") do |value|
        case value
        when "text"
          options.format = Format::Text
        when "json"
          options.format = Format::Json
        else
          options.usage_error = true
          @error_io.puts "jinja-lint: unknown format #{value.inspect} (expected text or json)"
        end
      end
      parser.on("--list-rules", "List the available rules and exit") do |_flag|
        options.list_rules = true
      end
      parser.on("-v", "--version", "Print the version and exit") do |_flag|
        options.version = true
      end
      parser.on("-h", "--help", "Show this help and exit") do |_flag|
        options.help = true
      end
      parser.unknown_args do |before, after|
        options.paths.concat(before)
        options.paths.concat(after)
      end
      parser.invalid_option do |flag|
        options.usage_error = true
        @error_io.puts "jinja-lint: unknown option #{flag}"
      end
      parser.missing_option do |flag|
        options.usage_error = true
        @error_io.puts "jinja-lint: option #{flag} requires a value"
      end
      parser.parse(argv)
      {parser, options}
    end
  end
end
