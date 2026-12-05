require "minitest/autorun"
require "file_utils"
require "../src/jinja_lint"

FIXTURES = File.join(__DIR__, "fixtures")

# Runs the CLI in-process: {exit status, stdout, stderr}. `input` feeds
# --stdin.
def run_cli(arguments : Array(String) = [] of String,
            input : String = "") : Tuple(Int32, String, String)
  output = IO::Memory.new
  error_io = IO::Memory.new
  status = JinjaLint::CLI.run(arguments, output, error_io, IO::Memory.new(input))
  {status, output.to_s, error_io.to_s}
end

# Creates a throwaway directory, yields it, and removes it afterwards.
def with_tmp_dir(&)
  directory = File.join(Dir.tempdir, "jinja-lint-test-#{Random.rand(1_000_000_000)}")
  Dir.mkdir_p(directory)
  begin
    yield directory
  ensure
    FileUtils.rm_rf(directory)
  end
end

# Builds a Source for rule-level tests that do not touch the filesystem.
def lint_source(text : String, path : String = "template.j2") : JinjaLint::Source
  JinjaLint::Source.new(path, text)
end
