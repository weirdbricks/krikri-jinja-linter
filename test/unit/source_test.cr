require "../minitest_helper"

describe JinjaLint::Source do
  it "keeps the path and text it was built from" do
    source = JinjaLint::Source.new("templates/a.j2", "{{ name }}")
    assert_equal "templates/a.j2", source.path
    assert_equal "{{ name }}", source.text
  end

  it "splits text into lines without the terminators" do
    source = JinjaLint::Source.new("a.j2", "one\ntwo\n")
    assert_equal ["one", "two"], source.lines
    assert_equal 2, source.line_count
  end

  it "reports no lines for an empty template" do
    source = JinjaLint::Source.new("empty.j2", "")
    assert_equal 0, source.line_count
    assert_empty source.lines
  end

  it "counts every line of a template with blank lines" do
    assert_equal 3, JinjaLint::Source.new("b.j2", "{% if x %}\n\n{% endif %}").line_count
  end
end
