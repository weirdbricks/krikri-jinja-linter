require "../minitest_helper"

describe JinjaLint::CLI do
  it "exits 0 and prints nothing for a clean template" do
    with_tmp_dir do |directory|
      path = File.join(directory, "ok.j2")
      File.write(path, "{{ name }}")

      status, output, error_io = run_cli([path])
      assert_equal JinjaLint::CLI::EXIT_OK, status
      assert_empty output
      assert_empty error_io
    end
  end

  it "exits 1 and points at the broken line" do
    with_tmp_dir do |directory|
      path = File.join(directory, "broken.j2")
      File.write(path, "{% if x %}")

      status, output, _error_io = run_cli([path])
      assert_equal JinjaLint::CLI::EXIT_FINDINGS, status
      assert_includes output, "#{path}:1: error[S0]"
      assert_includes output, "1 problem(s) in 1 template(s)"
    end
  end

  it "walks a directory and ignores non-template files" do
    with_tmp_dir do |directory|
      File.write(File.join(directory, "ok.j2"), "{{ name }}")
      File.write(File.join(directory, "bad.j2"), "{% endfor %}")
      File.write(File.join(directory, "ignored.yml"), "{% endfor %}")

      status, output, _error_io = run_cli([directory])
      assert_equal JinjaLint::CLI::EXIT_FINDINGS, status
      assert_includes output, "bad.j2:1: error[S0]"
      refute_includes output, "ignored.yml"
    end
  end

  it "sorts findings by path" do
    with_tmp_dir do |directory|
      File.write(File.join(directory, "b.j2"), "{% endfor %}")
      File.write(File.join(directory, "a.j2"), "{% endfor %}")

      _status, output, _error_io = run_cli([directory])
      lines = output.lines
      assert_includes lines[0], "a.j2"
      assert_includes lines[1], "b.j2"
      assert_includes lines[2], "2 problem(s) in 2 template(s)"
    end
  end

  it "exits 0 for a directory with no templates" do
    with_tmp_dir do |directory|
      File.write(File.join(directory, "notes.txt"), "{% endfor %}")

      status, output, _error_io = run_cli([directory])
      assert_equal JinjaLint::CLI::EXIT_OK, status
      assert_empty output
    end
  end

  it "emits one JSON object per finding" do
    with_tmp_dir do |directory|
      path = File.join(directory, "broken.j2")
      File.write(path, "{% endfor %}")

      status, output, _error_io = run_cli(["--format", "json", path])
      assert_equal JinjaLint::CLI::EXIT_FINDINGS, status

      findings = JSON.parse(output).as_a
      assert_equal 1, findings.size
      finding = findings.first
      assert_equal path, finding["path"].as_s
      assert_equal 1, finding["line"].as_i
      assert_equal "error", finding["severity"].as_s
      assert_equal "S0", finding["rule"].as_s
      assert_equal "jinja-syntax-error", finding["name"].as_s
      refute_empty finding["message"].as_s
    end
  end

  it "emits an empty JSON array when nothing fires" do
    with_tmp_dir do |directory|
      path = File.join(directory, "ok.j2")
      File.write(path, "{{ name }}")

      status, output, _error_io = run_cli(["--format=json", path])
      assert_equal JinjaLint::CLI::EXIT_OK, status
      assert_empty JSON.parse(output).as_a
    end
  end

  it "accepts an explicit text format" do
    with_tmp_dir do |directory|
      path = File.join(directory, "ok.j2")
      File.write(path, "{{ name }}")

      status, _output, _error_io = run_cli(["-f", "text", path])
      assert_equal JinjaLint::CLI::EXIT_OK, status
    end
  end

  it "lists the rules" do
    status, output, _error_io = run_cli(["--list-rules"])
    assert_equal JinjaLint::CLI::EXIT_OK, status
    assert_includes output, "S0"
    assert_includes output, "jinja-syntax-error"
  end

  it "prints the version" do
    status, output, _error_io = run_cli(["--version"])
    assert_equal JinjaLint::CLI::EXIT_OK, status
    assert_includes output, "jinja-lint"
    assert_includes output, JinjaLint::VERSION
  end

  it "prints help" do
    status, output, _error_io = run_cli(["--help"])
    assert_equal JinjaLint::CLI::EXIT_OK, status
    assert_includes output, "Usage: jinja-lint"
    assert_includes output, "--list-rules"

    short_status, short_output, _short_error = run_cli(["-h"])
    assert_equal JinjaLint::CLI::EXIT_OK, short_status
    assert_equal output, short_output
  end

  it "exits 2 for an unknown option" do
    status, _output, error_io = run_cli(["--bogus"])
    assert_equal JinjaLint::CLI::EXIT_USAGE, status
    assert_includes error_io, "unknown option --bogus"
  end

  it "exits 2 when an option value is missing" do
    status, _output, error_io = run_cli(["-f"])
    assert_equal JinjaLint::CLI::EXIT_USAGE, status
    assert_includes error_io, "requires a value"
  end

  it "exits 2 when no paths are given" do
    status, _output, error_io = run_cli
    assert_equal JinjaLint::CLI::EXIT_USAGE, status
    assert_includes error_io, "no paths"
  end

  it "exits 2 for a missing path" do
    status, _output, error_io = run_cli(["/nonexistent/template.j2"])
    assert_equal JinjaLint::CLI::EXIT_USAGE, status
    assert_includes error_io, "no such file"
  end

  it "exits 2 for an unknown format" do
    status, _output, error_io = run_cli(["--format", "xml", "template.j2"])
    assert_equal JinjaLint::CLI::EXIT_USAGE, status
    assert_includes error_io, "unknown format"
  end
  it "groups findings by file with --verbose" do
    with_tmp_dir do |directory|
      path = File.join(directory, "broken.j2")
      File.write(path, "{% endfor %}")

      status, output, _error_io = run_cli(["--verbose", path])
      assert_equal JinjaLint::CLI::EXIT_FINDINGS, status
      assert_includes output, "#{path}\n"
      assert_includes output, "  1: error[S0]"
    end
  end

  it "accepts -j as json output" do
    with_tmp_dir do |directory|
      path = File.join(directory, "broken.j2")
      File.write(path, "{% endfor %}")

      status, output, _error_io = run_cli(["-j", path])
      assert_equal JinjaLint::CLI::EXIT_FINDINGS, status
      assert_equal 1, JSON.parse(output).as_a.size
    end
  end

  it "lists the rules with the short flag" do
    status, output, _error_io = run_cli(["-l"])
    assert_equal JinjaLint::CLI::EXIT_OK, status
    assert_includes output, "jinja-statements-delimiter"
  end

  it "drops an ignored rule's findings" do
    with_tmp_dir do |directory|
      path = File.join(directory, "op.j2")
      File.write(path, "{{ a+b }}")

      status, output, error_io = run_cli(["-i", "S2", path])
      assert_equal JinjaLint::CLI::EXIT_OK, status
      assert_empty output
      assert_empty error_io
    end
  end

  it "accepts several ignored rules by name" do
    with_tmp_dir do |directory|
      path = File.join(directory, "op.j2")
      File.write(path, "{{ a+b }}")

      status, _output, _error_io = run_cli(["--ignore", "S1", "operator-enclosed-by-spaces", path])
      assert_equal JinjaLint::CLI::EXIT_OK, status
    end
  end

  it "reports a warned rule without failing" do
    with_tmp_dir do |directory|
      path = File.join(directory, "op.j2")
      File.write(path, "{{ a+b }}")

      status, output, _error_io = run_cli(["-w", "S2", path])
      assert_equal JinjaLint::CLI::EXIT_OK, status
      assert_includes output, "warning[S2]"
    end
  end

  it "exits 2 for an unknown rule in an ignore flag" do
    status, _output, error_io = run_cli(["--ignore=S9", "template.j2"])
    assert_equal JinjaLint::CLI::EXIT_USAGE, status
    assert_includes error_io, "unknown rule"
  end

  it "names a mistyped rule in the space separated ignore form" do
    status, _output, error_io = run_cli(["-i", "S9", "template.j2"])
    assert_equal JinjaLint::CLI::EXIT_USAGE, status
    assert_includes error_io, %(unknown rule "S9")
  end

  it "names a mistyped rule in a comma separated list" do
    status, _output, error_io = run_cli(["-w", "S2,S9", "template.j2"])
    assert_equal JinjaLint::CLI::EXIT_USAGE, status
    assert_includes error_io, %(unknown rule "S9")
  end

  it "stops reading rules at the -- separator" do
    status, _output, error_io = run_cli(["--", "-i"])
    assert_equal JinjaLint::CLI::EXIT_USAGE, status
    assert_includes error_io, "no such file or directory: -i"
  end

  it "exits 2 when an ignore flag has no rule" do
    status, _output, error_io = run_cli(["-i"])
    assert_equal JinjaLint::CLI::EXIT_USAGE, status
    assert_includes error_io, "needs at least one rule"
  end

  it "lints the extensions it is given" do
    with_tmp_dir do |directory|
      File.write(File.join(directory, "page.html"), "{{ a+b }}")

      skipped, output, _error_io = run_cli([directory])
      assert_equal JinjaLint::CLI::EXIT_OK, skipped
      assert_empty output

      status, _output, _error_io = run_cli(["--extensions", "j2,html", directory])
      assert_equal JinjaLint::CLI::EXIT_FINDINGS, status
    end
  end

  it "lints a template from standard input" do
    status, output, _error_io = run_cli(["--stdin"], "{{ a+b }}\n")
    assert_equal JinjaLint::CLI::EXIT_FINDINGS, status
    assert_includes output, "<stdin>:1"
  end

  it "exits 2 when --stdin is combined with paths" do
    status, _output, error_io = run_cli(["--stdin", "template.j2"])
    assert_equal JinjaLint::CLI::EXIT_USAGE, status
    assert_includes error_io, "--stdin"
  end

  it "honours a template's own disable comment" do
    with_tmp_dir do |directory|
      path = File.join(directory, "broken.j2")
      File.write(path, "{# j2lint: disable=jinja-syntax-error #}\n{% endfor %}")

      status, output, _error_io = run_cli([path])
      assert_equal JinjaLint::CLI::EXIT_OK, status
      assert_empty output
    end
  end
end
