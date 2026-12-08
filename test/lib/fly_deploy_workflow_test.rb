require "test_helper"

# Production deploys only after CI passes on main, and checks the live app
# afterwards (#360). Guards against the deploy drifting back to running on
# every push, in parallel with CI.
class FlyDeployWorkflowTest < ActiveSupport::TestCase
  DEPLOY = YAML.load_file(Rails.root.join(".github/workflows/fly-deploy.yml"))
  CI = YAML.load_file(Rails.root.join(".github/workflows/ci.yml"))

  # YAML reads the `on:` key as true.
  def triggers(workflow) = workflow["on"] || workflow[true]

  test "deploys after the CI workflow completes on main, not on push" do
    run = triggers(DEPLOY)["workflow_run"]

    assert_equal [ CI["name"] ], run["workflows"]
    assert_equal [ "completed" ], run["types"]
    assert_equal [ "main" ], run["branches"]
    assert_not triggers(DEPLOY).key?("push")
    assert triggers(DEPLOY).key?("workflow_dispatch"), "keep a manual deploy"
  end

  test "deploys only a passing push run or a manual run from main, and checks the live app" do
    job = DEPLOY["jobs"]["deploy"]

    assert_match "workflow_run.conclusion == 'success'", job["if"]
    assert_match "workflow_run.event == 'push'", job["if"]
    assert_match "github.ref == 'refs/heads/main'", job["if"]
    assert_match "workflow_run.head_sha", job["steps"].first.dig("with", "ref")
    deploy = job["steps"].find { |step| step["run"].to_s.include?("flyctl deploy") }
    assert_equal "${{ steps.pick.outputs.sha }}", deploy.dig("env", "SHA")
    smoke = job["steps"].find { |step| step["name"] == "Check the live app answers" }
    assert_match "/up", smoke["run"]
    assert_match "/session/new", smoke["run"]
  end

  test "deploys the tip of main only, failing loudly if main can't be read" do
    pick = DEPLOY["jobs"]["deploy"]["steps"].find { |step| step["id"] == "pick" }

    assert_match "set -euo pipefail", pick["run"]
    assert_match "git ls-remote origin refs/heads/main", pick["run"]
    assert_match "Could not read the tip of main", pick["run"]
    assert_match "actions/workflows/ci.yml/runs?head_sha=$tip", pick["run"]
    assert_equal "read", DEPLOY["jobs"]["deploy"].dig("permissions", "actions")
    assert_equal "read", DEPLOY["jobs"]["deploy"].dig("permissions", "contents")
  end
end
