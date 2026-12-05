require "../minitest_helper"

describe JinjaLint::Linter do
  it "reports nothing for every clean fixture" do
    paths = JinjaLint::Linter.templates_in(File.join(FIXTURES, "clean"))
    refute_empty paths
    linter = JinjaLint::Linter.new
    paths.each do |path|
      assert_empty linter.lint_file(path), "#{path} should lint clean"
    end
  end

  it "reports each violation corpus with the rule it exercises" do
    corpora = {
      "broken"          => "S0",
      "decorator"       => "S1",
      "spacing"         => "S2",
      "indentation"     => "S3",
      "singlespace"     => "S4",
      "tabs"            => "S5",
      "delimiters"      => "S6",
      "statements"      => "S7",
      "outputdelimiter" => "S8",
      "lowercase"       => "V1",
      "variableformat"  => "V2",
    }
    linter = JinjaLint::Linter.new
    corpora.each do |directory, rule_id|
      paths = JinjaLint::Linter.templates_in(File.join(FIXTURES, directory))
      refute_empty paths, "#{directory} should hold fixtures"
      paths.each do |path|
        rule_ids = linter.lint_file(path).map(&.rule_id)
        rule_ids.uniq!
        assert_equal [rule_id], rule_ids, "#{path} should only report #{rule_id}"
      end
    end
  end

  it "lints text without touching the filesystem" do
    linter = JinjaLint::Linter.new
    assert_empty linter.lint("inline.j2", "{{ name }}")
    assert_equal 1, linter.lint("inline.j2", "{% endfor %}").size
  end

  it "raises when an explicitly linted file does not exist" do
    assert_raises(File::NotFoundError) do
      JinjaLint::Linter.new.lint_file("/nonexistent/template.j2")
    end
  end

  it "exposes the rule set it was built with" do
    assert_equal JinjaLint::Rules.all.size, JinjaLint::Linter.new.rules.size
  end

  it "runs only the rules it was given" do
    silent = JinjaLint::Linter.new([] of JinjaLint::Rule)
    assert_empty silent.lint("t.j2", "{% endfor %}")

    syntactic = JinjaLint::Linter.new([JinjaLint::Rules::SyntaxError.new] of JinjaLint::Rule)
    assert_equal 1, syntactic.lint("t.j2", "{% endfor %}").size
  end

  it "matches the template extensions a directory walk picks up" do
    assert JinjaLint::Linter.template?("a.j2")
    assert JinjaLint::Linter.template?("a.jinja")
    assert JinjaLint::Linter.template?("a.jinja2")
    refute JinjaLint::Linter.template?("a.yml")
    refute JinjaLint::Linter.template?("j2")
  end

  it "walks directories recursively and skips other files" do
    with_tmp_dir do |directory|
      nested = File.join(directory, "nested")
      Dir.mkdir_p(nested)
      File.write(File.join(directory, "top.j2"), "{{ a }}")
      File.write(File.join(nested, "deep.jinja"), "{{ b }}")
      File.write(File.join(nested, "notes.txt"), "{% endfor %}")

      paths = JinjaLint::Linter.templates_in(directory)
      assert_equal 2, paths.size
      assert_includes paths, File.join(directory, "top.j2")
      assert_includes paths, File.join(nested, "deep.jinja")
    end
  end

  it "keeps explicitly named files and expands directories" do
    directory = File.join(FIXTURES, "clean")
    explicit = File.join(directory, "basic.j2")
    assert_equal [explicit], JinjaLint::Linter.expand([explicit])

    expected = JinjaLint::Linter.templates_in(directory)
    expected.uniq!
    expected.sort!
    assert_equal expected, JinjaLint::Linter.expand([directory])
  end

  it "de-duplicates and sorts the expanded list" do
    directory = File.join(FIXTURES, "clean")
    explicit = File.join(directory, "basic.j2")
    expanded = JinjaLint::Linter.expand([directory, explicit, directory])
    sorted = expanded.dup
    sorted.sort!
    assert_equal sorted, expanded
    assert_equal expanded.uniq.size, expanded.size
  end
end
