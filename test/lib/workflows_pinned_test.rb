require "test_helper"

# GitHub Actions run with the Fly API token, so every third-party action is
# pinned to a full commit SHA (Dependabot bumps them through reviewed PRs) and
# every workflow gets a read-only repository token (#361).
class WorkflowsPinnedTest < ActiveSupport::TestCase
  WORKFLOWS = Dir[Rails.root.join(".github/workflows/*.{yml,yaml}")]

  test "there are workflows to check" do
    assert_not_empty WORKFLOWS
  end

  test "every action is pinned to a 40-character commit SHA with its version alongside" do
    WORKFLOWS.each do |path|
      File.readlines(path).grep(/^\s*-?\s*uses:/).each do |line|
        assert_match %r{uses:\s+[\w.-]+/[\w./-]+@[0-9a-f]{40}\s+#\s+\S+}, line,
          "#{File.basename(path)}: pin to a commit SHA with a version comment: #{line.strip}"
      end
    end
  end

  test "every workflow declares a read-only token" do
    WORKFLOWS.each do |path|
      permissions = YAML.load_file(path)["permissions"]
      assert_equal({ "contents" => "read" }, permissions, "#{File.basename(path)} needs `permissions: contents: read`")
    end
  end
end
