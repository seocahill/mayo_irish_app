require "test_helper"
require "open3"
require Rails.root.join("lib/middleware/immutable_assets")

class ImmutableAssetsTest < ActiveSupport::TestCase
  IMMUTABLE = "public, max-age=31536000, immutable".freeze
  DEFAULT = "public, max-age=3600".freeze

  setup do
    @public = Dir.mktmpdir
    FileUtils.mkdir_p(File.join(@public, "assets/controllers"))
    File.write(File.join(@public, "assets/tailwind-0716391e.css"), "body{}")
    File.write(File.join(@public, "assets/controllers/blocks_controller-22bd1b56.js"), "export {}")
    File.write(File.join(@public, "assets/.manifest.json"), "{}")
    File.write(File.join(@public, "robots.txt"), "User-agent: *")
    File.write(File.join(@public, "icon.png"), "png")
    rails = ->(_env) { [404, { "cache-control" => "no-cache" }, ["not found"]] }
    static = ActionDispatch::Static.new(rails, @public, headers: { "cache-control" => DEFAULT })
    @app = ImmutableAssets.new(static)
  end

  teardown { FileUtils.remove_entry(@public) }

  def request(path, method: "GET", **headers)
    env = Rack::MockRequest.env_for(path, method: method)
    headers.each { |name, value| env["HTTP_#{name.to_s.upcase}"] = value }
    status, response_headers, _body = @app.call(env)
    [status, response_headers["cache-control"]]
  end

  test "fingerprinted assets are cached for a year and marked immutable" do
    assert_equal [200, IMMUTABLE], request("/assets/tailwind-0716391e.css")
    assert_equal [200, IMMUTABLE], request("/assets/controllers/blocks_controller-22bd1b56.js")
  end

  test "HEAD, revalidation and range requests of an asset get the same header" do
    assert_equal [200, IMMUTABLE], request("/assets/tailwind-0716391e.css", method: "HEAD")
    last_modified = File.mtime(File.join(@public, "assets/tailwind-0716391e.css")).httpdate
    assert_equal [304, IMMUTABLE], request("/assets/tailwind-0716391e.css", if_modified_since: last_modified)
    assert_equal [206, IMMUTABLE], request("/assets/tailwind-0716391e.css", range: "bytes=0-1")
  end

  test "public files without a digest keep the shorter default" do
    assert_equal [200, DEFAULT], request("/robots.txt")
    assert_equal [200, DEFAULT], request("/icon.png")
    assert_equal [200, DEFAULT], request("/assets/.manifest.json")
  end

  test "a missing asset falls through to the app and is not cached" do
    assert_equal [404, "no-cache"], request("/assets/missing-12345678.js")
  end

  test "a path that climbs out of assets is not marked immutable" do
    assert_not_equal IMMUTABLE, request("/assets/../robots.txt").last
  end
end

class ProductionAssetServingTest < ActiveSupport::TestCase
  test "production puts ImmutableAssets directly in front of the static file server" do
    env = { "RAILS_ENV" => "production", "SECRET_KEY_BASE_DUMMY" => "1" }
    output, status = Open3.capture2e(env, "bin/rails", "middleware", chdir: Rails.root.to_s)
    assert status.success?, output
    stack = output.lines.grep(/^use /).map { |line| line.split.last }
    static = stack.index("ActionDispatch::Static")
    assert static, "ActionDispatch::Static should be in the production stack"
    assert_equal "ImmutableAssets", stack[static - 1]
  end

  test "fly.toml has no statics block, which would bypass the app's headers" do
    assert_no_match(/^\[\[statics\]\]/, Rails.root.join("fly.toml").read)
  end
end
