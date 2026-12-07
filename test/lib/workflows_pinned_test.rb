require "test_helper"

# GitHub Actions run with the Fly API token, so every third-party action is
# pinned to a full commit SHA (Dependabot bumps the SHA and its version
# comment) and every workflow starts from a read-only repository token (#361).
class WorkflowsPinnedTest < ActiveSupport::TestCase
  WORKFLOWS = Dir[Rails.root.join(".github/workflows/*.{yml,yaml}")]
  SHA_PIN = %r{\A[\w.-]+/[\w./-]+@[0-9a-f]{40}\z}
  DOCKER_PIN = %r{\Adocker://\S+@sha256:[0-9a-f]{64}\z}

  test "there are workflows to check" do
    assert_not_empty WORKFLOWS
  end

  test "every action is pinned to a 40-character commit SHA with its version alongside" do
    WORKFLOWS.each do |path|
      name = File.basename(path)
      source = File.read(path)

      actions_in(YAML.load_file(path)).each do |uses|
        next if uses.start_with?("./") # local actions live in this repo

        assert_match(/#{SHA_PIN}|#{DOCKER_PIN}/o, uses, "#{name}: pin #{uses} to a commit SHA")
        assert_match(/uses:\s*["']?#{Regexp.escape(uses)}["']?\s+#\s*\S+/, source, "#{name}: add the version as a comment after #{uses}")
      end
    end
  end

  test "every workflow starts from a read-only token" do
    WORKFLOWS.each do |path|
      permissions = YAML.load_file(path)["permissions"]
      assert_kind_of Hash, permissions, "#{File.basename(path)} needs a top-level `permissions:` block"
      assert_equal "read", permissions["contents"], "#{File.basename(path)}: top-level `contents` should be read (grant write per job if needed)"
    end
  end

  private
    # `uses:` of reusable-workflow jobs and of every step.
    def actions_in(workflow)
      workflow.fetch("jobs", {}).values.flat_map do |job|
        [ job["uses"], *Array(job["steps"]).map { |step| step["uses"] } ].compact
      end
    end
end
