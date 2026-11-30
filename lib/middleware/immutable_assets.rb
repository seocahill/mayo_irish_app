# Lets phones keep the app's fingerprinted CSS, JS and fonts for a year.
#
# Files under /assets have a digest in their name (tailwind-0716391e.css), so a
# new version always has a new address and the old one never changes. Other
# public files (icons, robots.txt) keep the shorter default from
# config.public_file_server.headers. Production only: see production.rb.
class ImmutableAssets
  PREFIX = "/assets/".freeze
  CACHE_CONTROL = "public, max-age=#{365 * 24 * 60 * 60}, immutable".freeze

  def initialize(app)
    @app = app
  end

  def call(env)
    status, headers, body = @app.call(env)
    if env["PATH_INFO"].to_s.start_with?(PREFIX) && (status == 200 || status == 304)
      headers["cache-control"] = CACHE_CONTROL
    end
    [status, headers, body]
  end
end
