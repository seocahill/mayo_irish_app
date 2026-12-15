# Proves the Litestream backup can be restored (#358). Restores the latest
# replica into a scratch file, checks it is a sound SQLite database, and compares
# it with the live one: the key tables must be there and not far behind, and the
# newest change in the backup must be recent. Read-only against the live
# database; the scratch file is deleted afterwards. Run after each deploy and
# twice a week by .github/workflows/backup-drill.yml via `bin/rails litestream:drill`.
require "open3"

class BackupDrill
  Failed = Class.new(StandardError)

  # Learner progress and the course: the tables that would hurt most to lose.
  TABLES = %w[users sessions lessons vocabulary_items quiz_reviews review_logs].freeze
  # The backup may trail the live database by a few writes, never by much.
  MAX_LAG = 1.hour
  MIN_SHARE = 0.9

  Table = Data.define(:name, :live, :backup)
  Result = Data.define(:integrity, :tables, :lag, :problems) do
    def ok? = problems.empty?
  end

  # config and enabled come from lib/tasks/litestream.rake, which writes the
  # Litestream config the app replicates with.
  def initialize(config:, enabled:, database: ActiveRecord::Base.connection_db_config.database,
                 executable: -> { Litestream::Commands.executable })
    @database = database
    @config = config
    @enabled = enabled
    @executable = executable
  end

  def run
    raise Failed, "no backup configured: BUCKET_NAME is not set (or DISABLE_LITESTREAM is on), so nothing is replicated" unless @enabled

    Dir.mktmpdir("backup-drill") do |dir|
      path = File.join(dir, "drill.sqlite3")
      restore(path)
      backup = SQLite3::Database.new(path, readonly: true)
      begin
        compare(backup)
      ensure
        backup.close
      end
    end
  end

  def self.report(result)
    lines = result.tables.map { |t| format("  %-18s live %7d  backup %7s", t.name, t.live, t.backup || "missing") }
    lag = result.lag ? "#{result.lag.round}s" : "unknown"
    [ "Integrity check: #{result.integrity}", "Backup behind live by: #{lag}", *lines,
      *(result.problems.map { |p| "PROBLEM: #{p}" }), result.ok? ? "Backup drill passed." : "Backup drill FAILED." ].join("\n")
  end

  private
    def restore(path)
      output, status = Open3.capture2e(@executable.call, "restore", "-config", @config.to_s,
                                       "-o", path, "-integrity-check", "full", @database.to_s)
      raise Failed, "restore failed: #{output.strip.lines.last(3).join.strip}" unless status.success?
      raise Failed, "restore produced no database" unless File.size?(path)
    end

    def compare(backup)
      problems = []
      integrity = backup.get_first_value("PRAGMA integrity_check").to_s
      problems << "integrity check says: #{integrity}" unless integrity == "ok"

      present = backup.execute("SELECT name FROM sqlite_master WHERE type = 'table'").flatten
      tables = TABLES.map do |name|
        live = live_connection.select_value("SELECT COUNT(*) FROM #{live_connection.quote_table_name(name)}").to_i
        unless present.include?(name)
          problems << "#{name} is missing from the backup"
          next Table.new(name:, live:, backup: nil)
        end
        count = backup.get_first_value("SELECT COUNT(*) FROM \"#{name}\"").to_i
        problems << "#{name} is empty in the backup but has #{live} rows live" if live.positive? && count.zero?
        problems << "#{name} has #{count} rows in the backup, #{live} live" if count.positive? && count < live * MIN_SHARE
        Table.new(name:, live:, backup: count)
      end

      lag = lag(backup, present)
      problems << "the backup is #{(lag / 60).round} minutes behind live" if lag && lag > MAX_LAG

      Result.new(integrity:, tables:, lag:, problems:)
    end

    # Seconds between the newest change live and the newest change in the backup.
    def lag(backup, present)
      tables = TABLES & present
      live = latest(tables) { |sql| live_connection.select_value(sql) }
      restored = latest(tables) { |sql| backup.get_first_value(sql) }
      return unless live && restored

      [ live - restored, 0 ].max
    end

    def latest(tables)
      tables.filter_map { |name| yield("SELECT MAX(updated_at) FROM \"#{name}\"") }
            .map { |value| Time.find_zone("UTC").parse(value.to_s) }.max
    end

    def live_connection
      ActiveRecord::Base.connection
    end
end
