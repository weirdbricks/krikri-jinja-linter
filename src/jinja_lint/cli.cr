require "option_parser"

require "./diagnostic"
require "./linter"
require "./rules"
require "./source"

module JinjaLint
  # Command line interface: exit 0 when nothing fires, 1 when at least one rule
  # does, 2 on a usage error.
  class CLI
    EXIT_OK       = 0
    EXIT_FINDINGS = 1
    EXIT_USAGE    = 2

    # The path shown for a template read from standard input.
    STDIN_PATH = "<stdin>"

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
      property? verbose = false
      property? stdin = false
      property paths = [] of String
      property ignored = [] of String
      property warned = [] of String
      property extensions = Linter::TEMPLATE_EXTENSIONS
    end

    def self.run(argv : Array(String), output : IO = STDOUT, error_io : IO = STDERR,
                 input : IO = STDIN) : Int32
      new(output, error_io, input).run(argv)
    end

    def initialize(@output : IO, @error_io : IO, @input : IO = STDIN)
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
      return EXIT_USAGE unless valid_paths?(options)

      linter = Linter.new(enabled_rules(options))
      if options.stdin?
        diagnostics = linter.lint(Source.new(STDIN_PATH, @input.gets_to_end))
        return report(diagnostics.sort_by!(&.sort_key), 1, options)
      end

      templates = Linter.expand(options.paths, options.extensions)
      report(lint(linter, templates), templates.size, options)
    end

    private def lint(linter : Linter, templates : Array(String)) : Array(Diagnostic)
      found = [] of Diagnostic
      templates.each { |path| found.concat(linter.lint_file(path)) }
      found.sort_by!(&.sort_key)
    end

    # The configured rule set minus the rules `--ignore` names. Ignored rules are
    # dropped before linting, so their findings never appear at all.
    private def enabled_rules(options : Options) : Array(Rule)
      ignored = rule_ids(options.ignored)
      Rules.all.reject { |rule| ignored.includes?(rule.id) }
    end

    # Maps `--ignore`/`--warn` values (IDs or names) to rule IDs.
    private def rule_ids(values : Array(String)) : Array(String)
      values.compact_map { |value| Rules.find(value).try(&.id) }
    end

    private def report(diagnostics : Array(Diagnostic), template_count : Int32,
                       options : Options) : Int32
      warned = rule_ids(options.warned)
      findings = diagnostics.map do |diagnostic|
        warned.includes?(diagnostic.rule_id) ? diagnostic.with_severity(Severity::Warning) : diagnostic
      end

      if options.format.json?
        @output.puts findings.to_json
      elsif options.verbose?
        print_verbose(findings)
      else
        findings.each { |diagnostic| @output.puts diagnostic }
      end

      unless findings.empty? || options.format.json?
        @output.puts "#{findings.size} problem(s) in #{template_count} template(s)"
      end

      # `--warn` moves a rule out of the failure set: its findings are still
      # printed, but they no longer make the run fail.
      failing = findings.reject { |diagnostic| warned.includes?(diagnostic.rule_id) }
      failing.empty? ? EXIT_OK : EXIT_FINDINGS
    end

    # Verbose output groups the findings under the file they belong to, so a
    # multi-file run reads like a report instead of one flat list.
    private def print_verbose(findings : Array(Diagnostic)) : Nil
      findings.group_by(&.path).each do |path, group|
        @output.puts path
        group.each do |diagnostic|
          location = "#{diagnostic.line}"
          location += ":#{diagnostic.column}" if diagnostic.column
          @output.puts "  #{location}: #{diagnostic.severity_label}[#{diagnostic.rule_id}] #{diagnostic.message}"
        end
      end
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

    private def valid_paths?(options : Options) : Bool
      if options.stdin?
        if options.paths.empty?
          return true
        end
        @error_io.puts "jinja-lint: --stdin reads the template from standard input, so no paths are allowed"
        return false
      end
      if options.paths.empty?
        @error_io.puts "jinja-lint: no paths given (try --help)"
        return false
      end
      missing = options.paths.reject { |path| File.exists?(path) }
      missing.each { |path| @error_io.puts "jinja-lint: no such file or directory: #{path}" }
      missing.empty?
    end

    private def parse(argv : Array(String)) : {OptionParser, Options}
      options = Options.new
      parser = OptionParser.new
      parser.banner = "Usage: jinja-lint [options] PATH..."
      parser.on("-f FORMAT", "--format=FORMAT", "Output format: text (default) or json") do |value|
        options.format = parse_format(value, options)
      end
      parser.on("-j", "--json", "Shorthand for --format json") do |_flag|
        options.format = Format::Json
      end
      parser.on("-e LIST", "--extensions=LIST",
        "Comma separated template extensions (default: j2,jinja,jinja2)") do |value|
        options.extensions = parse_extensions(value, options)
      end
      parser.on("-s", "--stdin", "Read the template from standard input") do |_flag|
        options.stdin = true
      end
      parser.on("-v", "--verbose", "Group the findings by file") do |_flag|
        options.verbose = true
      end
      parser.on("-l", "--list", "List the available rules and exit") do |_flag|
        options.list_rules = true
      end
      parser.on("--list-rules", "Alias for --list") do |_flag|
        options.list_rules = true
      end
      parser.on("--version", "Print the version and exit") do |_flag|
        options.version = true
      end
      parser.on("-h", "--help", "Show this help and exit") do |_flag|
        options.help = true
      end
      parser.separator("")
      parser.separator("Rule selection, by ID or name, comma separated and repeatable:")
      parser.separator("  -i, --ignore RULE...   drop these rules from the run")
      parser.separator("  -w, --warn RULE...     report these rules, but exit 0")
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
      parser.parse(rule_options(argv, options))
      {parser, options}
    end

    # `--ignore` and `--warn` take a list of rule IDs or names, either repeated
    # or as a space or comma separated list: `-i S1 S2 -- templates/`. They are
    # pulled out of argv here because OptionParser consumes one value per flag.
    # A token that is not a rule stops the list unless the token is not a path
    # either, in which case it is a mistyped rule and reported as one.
    private def rule_options(argv : Array(String), options : Options) : Array(String)
      remaining = [] of String
      index = 0
      while index < argv.size
        arg = argv[index]
        if arg == "--"
          remaining.concat(argv[index..])
          break
        end
        if arg == "-i" || arg == "--ignore"
          index = read_rules(argv, index, options.ignored, options, arg)
        elsif arg == "-w" || arg == "--warn"
          index = read_rules(argv, index, options.warned, options, arg)
        elsif arg.starts_with?("--ignore=")
          read_rule_list(arg.split('=', 2)[1], options.ignored, options)
          index += 1
        elsif arg.starts_with?("--warn=")
          read_rule_list(arg.split('=', 2)[1], options.warned, options)
          index += 1
        else
          remaining << arg
          index += 1
        end
      end
      remaining
    end

    # Reads the rule list that follows a `-i`/`--ignore`/`-w`/`--warn` flag from
    # `start + 1` on and returns the index of the next flag or path, or reports a
    # usage error when nothing was named.
    private def read_rules(argv : Array(String), start : Int32, target : Array(String),
                           options : Options, flag : String) : Int32
      index = start + 1
      count = 0
      while index < argv.size
        value = argv[index]
        break if value == "--" || value.starts_with?('-')
        known, unknown = split_rules(value)
        if unknown.empty?
          target.concat(known)
        elsif File.exists?(value)
          break
        else
          options.usage_error = true
          unknown.each { |name| @error_io.puts "jinja-lint: unknown rule #{name.inspect}" }
        end
        count += 1
        index += 1
      end
      if count == 0
        options.usage_error = true
        @error_io.puts "jinja-lint: #{flag} needs at least one rule id or name"
      end
      index
    end

    private def read_rule_list(value : String, target : Array(String), options : Options) : Nil
      known, unknown = split_rules(value)
      target.concat(known)
      unless unknown.empty?
        options.usage_error = true
        unknown.each { |name| @error_io.puts "jinja-lint: unknown rule #{name.inspect}" }
      end
    end

    # Splits a comma separated rule list into the names that are rules and the
    # names that are not.
    private def split_rules(value : String) : {Array(String), Array(String)}
      known = [] of String
      unknown = [] of String
      value.split(',').each do |entry|
        name = entry.strip
        next if name.empty?
        if Rules.find(name)
          known << name
        else
          unknown << name
        end
      end
      {known, unknown}
    end

    private def parse_format(value : String, options : Options) : Format
      case value
      when "text"
        Format::Text
      when "json"
        Format::Json
      else
        options.usage_error = true
        @error_io.puts "jinja-lint: unknown format #{value.inspect} (expected text or json)"
        options.format
      end
    end

    # `--extensions j2,html` is the friendly spelling; a leading dot is
    # optional, so `.j2` and `j2` mean the same thing.
    private def parse_extensions(value : String, options : Options) : Array(String)
      extensions = value.split(',').map(&.strip).reject(&.empty?).map do |extension|
        extension.starts_with?('.') ? extension : ".#{extension}"
      end
      if extensions.empty?
        options.usage_error = true
        @error_io.puts "jinja-lint: --extensions needs at least one extension"
        return options.extensions
      end
      extensions
    end
  end
end
