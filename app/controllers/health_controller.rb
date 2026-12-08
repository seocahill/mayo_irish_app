# The health check Fly and uptime monitors call (#359). Rails' own /up only says
# the app booted; this one also reads the database and checks the volume it
# lives on can be written to (without writing), so a missing, locked or corrupt
# database shows as down. 200 "ok", or 503 with a one-word reason. No sign-in,
# no data in the response; production keeps /up out of the logs.
class HealthController < ActionController::Base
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

    def database_readable?
      ActiveRecord::Base.connection.select_value("SELECT 1")
      User.limit(1).pick(:id) # a real table, so a missing or corrupt file fails here
      true
    rescue StandardError => error
      Rails.logger.error("Health check: database unreadable (#{error.class})")
      false
    end

    # The directory holding the SQLite file (/data in production), which also
    # needs to take the -wal and -shm files.
    def storage_writable?
      database = ActiveRecord::Base.connection_db_config.database.to_s
      File.writable?(File.dirname(File.expand_path(database, Rails.root)))
    end
end
