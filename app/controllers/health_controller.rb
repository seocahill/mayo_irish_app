# The health check Fly and uptime monitors call (#359). Rails' own /up only says
# the app booted; this one also reads the database and checks the volume it
# lives on can be written to (without writing), so a missing, locked or corrupt
# database shows as down. 200 "ok", or 503 with a one-word reason. No sign-in,
# no data in the response; production keeps /up out of the logs, apart from
# one error line per failed check saying why.
class HealthController < ActionController::Base
  rescue_from(StandardError) do |error|
    Rails.logger.error("Health check: failed (#{error.class})")
    render plain: "error", status: :service_unavailable
  end

  def show
    reason = problem
    if reason
      render plain: reason, status: :service_unavailable
    else
      render plain: "ok"
    end
  end

  private
    def problem
      return "database" unless database_readable?
      "storage" unless storage_writable?
    end

    # The file must still be there (open connections keep reading a deleted
    # one) and a real table must read.
    def database_readable?
      unless File.exist?(database_path)
        Rails.logger.error("Health check: database file missing")
        return false
      end
      User.limit(1).pick(:id)
      true
    rescue StandardError => error
      Rails.logger.error("Health check: database unreadable (#{error.class})")
      false
    end

    # The directory holding the SQLite file (/data in production), which also
    # needs to take the -wal and -shm files.
    def storage_writable?
      return true if File.writable?(File.dirname(database_path))
      Rails.logger.error("Health check: database directory not writable")
      false
    end

    def database_path
      File.expand_path(ActiveRecord::Base.connection_db_config.database.to_s, Rails.root)
    end
end
