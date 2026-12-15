require "test_helper"

# The backup drill must actually run (#407): after every successful deploy of
# main, and twice a week on a schedule as a backstop, because GitHub can drop
# scheduled runs silently. It stays read-only and never overlaps itself.
class BackupDrillWorkflowTest < ActiveSupport::TestCase
  DRILL = YAML.load_file(Rails.root.join(".github/workflows/backup-drill.yml"))
  DEPLOY = YAML.load_file(Rails.root.join(".github/workflows/fly-deploy.yml"))

  # YAML reads the `on:` key as true.
  def triggers = DRILL["on"] || DRILL[true]

  test "runs after a deploy of main completes" do
    run = triggers["workflow_run"]

    assert_equal [ DEPLOY["name"] ], run["workflows"]
    assert_equal [ "completed" ], run["types"]
    assert_equal [ "main" ], run["branches"]
    assert triggers.key?("workflow_dispatch"), "keep a manual run"
  end

  test "only after a deploy that succeeded, from this repository" do
    condition = DRILL["jobs"]["drill"]["if"].squish

    assert_equal "github.event_name != 'workflow_run' || " \
                 "(github.event.workflow_run.conclusion == 'success' && " \
                 "github.event.workflow_run.head_repository.full_name == github.repository)", condition
  end

  test "is also scheduled on two days of the week" do
    days = triggers["schedule"].map { |entry| entry["cron"].split.last }

    assert_equal [ "0", "3" ], days.sort, "Sunday and Wednesday"
  end

  test "never overlaps, stays read-only and puts the backup's lag on the run's page" do
    assert_equal "backup-drill", DRILL["concurrency"]
    assert_equal({ "contents" => "read" }, DRILL["permissions"])

    summary = DRILL["jobs"]["drill"]["steps"].find { |step| step["name"] == "Summarise" }
    assert_equal "always()", summary["if"]
    assert_match "Backup behind live by", summary["run"]
    assert_match "GITHUB_STEP_SUMMARY", summary["run"]
  end

  test "runs nothing on production but the read-only drill, and insists on its pass line" do
    commands = DRILL["jobs"]["drill"]["steps"].filter_map { |step| step["run"] }.join("\n")
    remote = commands.scan(/flyctl ssh console .*-C "([^"]*)"/).flatten

    assert_equal [ "sh -c 'cd /rails && bin/rails litestream:drill 2>&1'" ], remote
    assert_match 'grep -q "Backup drill passed." drill.log && exit 0', commands
  end
end
