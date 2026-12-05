require "../minitest_helper"
require "yaml"

describe JinjaLint do
  it "starts at 0.1.0" do
    assert_equal "0.1.0", JinjaLint::VERSION
  end

  it "keeps shard.yml and VERSION in step" do
    shard = YAML.parse(File.read(File.join(__DIR__, "..", "..", "shard.yml")))
    assert_equal JinjaLint::VERSION, shard["version"].as_s
  end
end
