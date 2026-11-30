# Lets phones keep the app's fingerprinted CSS, JS and fonts for a year.
#
# Propshaft puts a digest in each file name under /assets
# (tailwind-0716391e.css), so a new version always has a new address and the
# old one never changes. Only names with a digest are marked immutable (the
# same test as ASSET_PATH in the service worker); everything else, such as
# icons, robots.txt and Propshaft's .manifest.json, keeps the shorter default
# from config.public_file_server.headers. Production only: see production.rb.
class ImmutableAssets
  FINGERPRINTED = %r{\A/assets/(?:[\w.-]+/)*[\w.-]+-[0-9a-f]{7,}\.[a-z0-9]+\z}
  CACHE_CONTROL = "public, max-age=#{365 * 24 * 60 * 60}, immutable".freeze
  CACHEABLE_STATUSES = [200, 206, 304].freeze

  def initialize(app)
    @app = app
  end

  def call(env)
    status, headers, body = @app.call(env)
    headers["cache-control"] = CACHE_CONTROL if CACHEABLE_STATUSES.include?(status) && fingerprinted?(env["PATH_INFO"].to_s)
    [status, headers, body]
  end

  private

  def fingerprinted?(path)
    !path.include?("..") && FINGERPRINTED.match?(path)
  end
end
