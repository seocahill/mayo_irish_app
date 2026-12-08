require "test_helper"
require "rake"

class BackupDrillTest < ActiveSupport::TestCase
  setup do
    @dir = Dir.mktmpdir("backup-drill-test")
    @replica = File.join(@dir, "replica.sqlite3")
    copy_live_database_to(@replica)
  end

  teardown { FileUtils.remove_entry(@dir) }

  test "passes when the restored backup matches the live database" do
    result = drill.run

    assert result.ok?, result.problems.inspect
    assert_equal "ok", result.integrity
    assert_equal BackupDrill::TABLES, result.tables.map(&:name)
    users = result.tables.find { |t| t.name == "users" }
    assert_equal User.count, users.live
    assert_equal User.count, users.backup
    assert_equal 0, result.lag
    assert_match "Backup drill passed.", BackupDrill.report(result)
  end

  test "restores into a scratch file with a full integrity check and deletes it afterwards" do
    drill.run

    args = File.read(File.join(@dir, "args")).split("\n")
    assert_equal [ "restore", "-config", "/rails/tmp/litestream.yml", "-o" ], args.first(4)
    assert_equal [ "-integrity-check", "full", "/data/production.sqlite3" ], args.last(3)
    assert_not File.exist?(args[4]), "the scratch copy should be removed"
  end

  test "fails clearly when no backup is configured" do
    error = assert_raises(BackupDrill::Failed) { drill(enabled: false).run }
    assert_match "no backup configured", error.message
  end

  test "fails with litestream's reason when the restore fails" do
    error = assert_raises(BackupDrill::Failed) { drill(script: "echo 'Error: no matching backup files available'; exit 1").run }
    assert_equal "restore failed: Error: no matching backup files available", error.message
  end

  test "fails when the restore writes nothing" do
    error = assert_raises(BackupDrill::Failed) { drill(script: "exit 0").run }
    assert_match "no database", error.message
  end

  test "flags empty and missing tables" do
    edit_replica { |db| db.execute("DELETE FROM users"); db.execute("DROP TABLE review_logs") }

    result = drill.run

    assert_not result.ok?
    assert_includes result.problems, "users is empty in the backup but has #{User.count} rows live"
    assert_includes result.problems, "review_logs is missing from the backup"
    assert_match "Backup drill FAILED.", BackupDrill.report(result)
  end

  test "flags a backup that is well behind the live database" do
    edit_replica do |db|
      BackupDrill::TABLES.each { |t| db.execute("UPDATE \"#{t}\" SET updated_at = '2020-01-01 00:00:00'") }
    end

    result = drill.run

    assert_not result.ok?
    assert result.lag > BackupDrill::MAX_LAG
    assert(result.problems.any? { |p| p.match?(/minutes behind live/) })
  end

  test "flags a table well short of the live one" do
    backup = User.count
    10.times { |i| User.create!(email_address: "drill#{i}@example.com", password: "secret-password-#{i}") }

    result = drill.run

    assert_includes result.problems, "users has #{backup} rows in the backup, #{User.count} live"
  end

  test "flags a backup whose integrity check fails" do
    result = BackupDrill.allocate.send(:compare, fake_backup(integrity: "*** in database main ***\nPage 3 is never used"))

    assert(result.problems.any? { |p| p.start_with?("integrity check says:") })
  end

  test "the rake task prints the result and passes" do
    passing = drill
    with_drill_task(passing) do |task|
      out, = capture_io { task.invoke }
      assert_match "Backup drill passed.", out
    end
  end

  test "the rake task reports a failure and exits non-zero" do
    assert_error_reported(BackupDrill::Failed) do
      with_drill_task(drill(enabled: false)) do |task|
        _out, err = capture_io do
          assert_raises(SystemExit) { task.invoke }
        end
        assert_match "Backup drill FAILED: no backup configured", err
      end
    end
  end

  private
    # A stand-in for the litestream binary: records its arguments, then copies
    # the prepared replica to the -o path (or runs the given script instead).
    def drill(enabled: true, script: nil)
      exe = File.join(@dir, "litestream")
      File.write(exe, <<~SH)
        #!/bin/sh
        printf '%s\\n' "$@" > #{@dir}/args
        #{script || %(cp #{@replica} "$5")}
      SH
      File.chmod(0o755, exe)
      BackupDrill.new(database: "/data/production.sqlite3", config: "/rails/tmp/litestream.yml",
                      enabled: enabled, executable: -> { exe })
    end

    def copy_live_database_to(path)
      SQLite3::Database.new(path) do |copy|
        backup = SQLite3::Backup.new(copy, "main", ActiveRecord::Base.connection.raw_connection, "main")
        backup.step(-1)
        backup.finish
      end
    end

    # Runs the litestream:drill task with BackupDrill.new returning the given
    # drill, and without writing the Litestream config first.
    def with_drill_task(drill)
      Rails.application.load_tasks unless Rake::Task.task_defined?("litestream:drill")
      task = Rake::Task["litestream:drill"]
      prerequisites = task.prerequisites.dup
      task.prerequisites.clear
      task.reenable
      BackupDrill.singleton_class.alias_method(:original_new, :new)
      BackupDrill.define_singleton_method(:new) { |**| drill }
      yield task
    ensure
      BackupDrill.singleton_class.alias_method(:new, :original_new)
      BackupDrill.singleton_class.remove_method(:original_new)
      task.prerequisites.replace(prerequisites)
    end

    # A restored database whose integrity check reports the given text.
    def fake_backup(integrity:)
      copy = SQLite3::Database.new(@replica)
      copy.define_singleton_method(:get_first_value) { |sql| sql.start_with?("PRAGMA") ? integrity : super(sql) }
      copy
    end

    def edit_replica(&)
      SQLite3::Database.new(@replica, &)
    end
end
