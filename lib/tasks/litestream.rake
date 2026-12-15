# frozen_string_literal: true
LITESTREAM_CONFIG = ENV["LITESTREAM_CONFIG"] || Rails.root.join("tmp/litestream.yml").to_s

# Litestream replicates to BUCKET_NAME. A preview app can point BUCKET_NAME at
# production's bucket (read-only credentials) to show its uploaded files, and
# sets DISABLE_LITESTREAM so it never restores from or replicates to it.
LITESTREAM_ENABLED = ENV["BUCKET_NAME"].present? && ENV["DISABLE_LITESTREAM"].blank?

LITESTREAM_TEMPLATE = <<-EOF
# This is the configuration file for litestream.
#
# For more details, see: https://litestream.io/reference/config/
#
dbs:
<% for db in @dbs -%>
  - path: <%= db %>
    replicas:
      - type: s3
        endpoint: $AWS_ENDPOINT_URL_S3
        bucket: $BUCKET_NAME
        path: storage/<%= File.basename(db) %>
        access-key-id: $AWS_ACCESS_KEY_ID
        secret-access-key: $AWS_SECRET_ACCESS_KEY
<% end -%>
EOF

namespace :litestream do
  task prepare: "db:load_config" do
    require "erubi"

    @dbs =
      ActiveRecord::Base
        .configurations
        .configs_for(env_name: "production", include_hidden: true)
        .select { |config| [ "sqlite3", "litedb" ].include? config.adapter }
        .map(&:database)

    result = eval(Erubi::Engine.new(LITESTREAM_TEMPLATE).src)

    unless File.exist?(LITESTREAM_CONFIG) && File.read(LITESTREAM_CONFIG) == result
      File.write(LITESTREAM_CONFIG, result)
    end

    @dbs.each do |db|
      next if File.exist?(db) || !LITESTREAM_ENABLED
      system "litestream restore -config #{LITESTREAM_CONFIG} -if-replica-exists #{db}"
      exit $?.exitstatus unless $?.exitstatus == 0
    end
  end

  # Proof that the backup restores (#358, run after each deploy, #407): restores the latest replica
  # into a scratch file and compares it with the live database, read-only.
  # Exits non-zero (and reports to Sentry when it is on) if anything is wrong.
  desc "Restore the latest backup to a scratch file and check it against the live database"
  task drill: [ "litestream:prepare", :environment ] do
    result = BackupDrill.new(config: LITESTREAM_CONFIG, enabled: LITESTREAM_ENABLED).run
    puts BackupDrill.report(result)
    raise BackupDrill::Failed, result.problems.join("; ") unless result.ok?
  rescue StandardError => error
    Rails.error.report(error, handled: true, severity: :error, source: "backup_drill")
    abort "Backup drill FAILED: #{error.message}"
  end

  task :run do
    require "shellwords"

    if LITESTREAM_ENABLED
      exec(*%w[bundle exec litestream replicate -config],
        LITESTREAM_CONFIG, "-exec", Shellwords.join(ARGV[1..]))
    else
      exec(*ARGV[1..])
    end
  end
end

namespace :db do
  task prepare: "litestream:prepare"
end
