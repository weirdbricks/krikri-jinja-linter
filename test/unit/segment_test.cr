require "../minitest_helper"

describe JinjaLint::Scanner do
  it "finds expressions, statements and comments in order" do
    segments = JinjaLint::Scanner.segments("{{ a }}\n{% if b %}x{% endif %}{# c #}")

    assert_equal 4, segments.size
    assert_equal JinjaLint::Segment::Kind::Expression, segments[0].kind
    assert_equal JinjaLint::Segment::Kind::Statement, segments[1].kind
    assert_equal JinjaLint::Segment::Kind::Statement, segments[2].kind
    assert_equal JinjaLint::Segment::Kind::Comment, segments[3].kind
    assert_equal " a ", segments[0].text
    assert_equal 2, segments[0].offset
  end

  it "ignores braces that are not jinja tags" do
    assert_empty JinjaLint::Scanner.segments(%({"a": 1}))
    assert_empty JinjaLint::Scanner.segments("a { b } c")
    assert_empty JinjaLint::Scanner.segments("{")
  end

  it "stops at the first unclosed tag" do
    segments = JinjaLint::Scanner.segments("{{ a }}\n{% if b %}\n{{ c")
    assert_equal 2, segments.size
  end

  it "does not treat a closer inside a quoted string as the end of the tag" do
    segments = JinjaLint::Scanner.segments(%({{ "}}" }}))
    assert_equal 1, segments.size
    assert_equal %( "}}" ), segments.first.text
  end

  it "balances braces inside an expression" do
    segments = JinjaLint::Scanner.segments(%({{ {'a': 1} }}))
    assert_equal 1, segments.size
    assert_equal %( {'a': 1} ), segments.first.text
  end

  it "does not let an apostrophe in a comment swallow the rest" do
    segments = JinjaLint::Scanner.segments("{# don't #}\n{{ a }}")
    assert_equal 2, segments.size
    assert_equal JinjaLint::Segment::Kind::Expression, segments.last.kind
  end

  it "counts offsets in bytes" do
    segments = JinjaLint::Scanner.segments("é{{ a }}")
    assert_equal 4, segments.first.offset
    assert_equal " a ", segments.first.text
  end

  it "strips whitespace-trim markers from the body" do
    segment = JinjaLint::Scanner.segments("{{- a -}}").first
    text, offset = segment.body
    assert_equal " a ", text
    assert_equal 3, offset

    statement = JinjaLint::Scanner.segments("{%- if a -%}").first
    text, offset = statement.body
    assert_equal " if a ", text
    assert_equal 3, offset
  end

  it "does not return tags that sit inside a raw block" do
    segments = JinjaLint::Scanner.segments("{% raw %}{{ not_a_tag }}{% endraw %}\n{{ a }}")
    assert_equal 3, segments.size
    assert_equal " raw ", segments[0].text
    assert_equal " endraw ", segments[1].text
    assert_equal JinjaLint::Segment::Kind::Expression, segments[2].kind
  end

  it "gives the first word of a tag body and its offset" do
    assert_equal({"if", 1}, JinjaLint::Scanner.first_word(" if x "))
    assert_equal({"endfor", 0}, JinjaLint::Scanner.first_word("endfor"))
    assert_nil JinjaLint::Scanner.first_word("1 + 2")
    assert_nil JinjaLint::Scanner.first_word("   ")
  end
end
