require "../minitest_helper"

private def identifiers(text : String, offset : Int32 = 0) : Array(String)
  names = [] of String
  JinjaLint::Identifier.each(text, offset) { |name, _position| names << name }
  names
end

describe JinjaLint::Identifier do
  it "finds plain variables" do
    assert_equal ["user", "count"], identifiers(" user + count ")
  end

  it "skips quoted strings" do
    assert_equal ["name"], identifiers(%( name ~ "Count" ))
  end

  it "skips attribute names, filters and keyword arguments" do
    assert_equal ["user"], identifiers(" user.Name | toJson(Value=1) ")
  end

  it "skips dict keys but not dict values" do
    assert_equal ["x"], identifiers(" {'Key': x} ")
    assert_equal ["data", "value"], identifiers(" data['Key'] | default(value) ")
  end

  it "skips test names after is" do
    assert_equal ["x"], identifiers(" x is DivisibleBy(3) ")
    assert_equal ["x", "y"], identifiers(" x is not defined and y ")
  end

  it "skips keywords and literals" do
    assert_equal ["a", "b"], identifiers(" a if b else None ")
    assert_equal ["item", "items"], identifiers(" for item in items ")
  end

  it "treats a comparison as a variable, not a keyword argument" do
    assert_equal ["a", "b"], identifiers(" a == b ")
  end

  it "reports offsets relative to the tag body" do
    positions = [] of Int32
    JinjaLint::Identifier.each(" x ", 10) { |_name, position| positions << position }
    assert_equal [11], positions
  end
end
