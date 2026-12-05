require "../minitest_helper"

private def space_violations(body : String, offset : Int32 = 0) : Array(Int32)
  JinjaLint::DecoratorSpace.violations(body, offset)
end

describe JinjaLint::DecoratorSpace do
  it "accepts a single space on each side of the body" do
    assert_empty space_violations(" if x ")
    assert_empty space_violations(" name ")
  end

  it "reports both sides when no space is given" do
    assert_equal [0, 4], space_violations("name")
  end

  it "reports both sides when the spaces are doubled" do
    assert_equal [2, 8], space_violations("  if x  ", 2)
  end

  it "reports a missing space on one side only" do
    assert_equal [0], space_violations("if x ")
    assert_equal [5], space_violations(" if x")
  end

  it "has nothing to separate in an empty or blank tag" do
    assert_empty space_violations("")
    assert_empty space_violations("   ")
  end

  it "leaves tab whitespace to the tabs rule" do
    assert_empty space_violations("\tif x\t")
    assert_empty space_violations(" \tif x\t ")
  end

  it "rejects a line break inside the tag" do
    assert_equal [0], space_violations("\nif x ")
    assert_equal [5], space_violations(" if x\n")
  end

  it "reports positions relative to the tag body offset" do
    assert_equal [12, 16], space_violations("name", 12)
  end
end
