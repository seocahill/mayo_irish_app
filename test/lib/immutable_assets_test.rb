require "test_helper"
require Rails.root.join("lib/middleware/immutable_assets")

class ImmutableAssetsTest < ActiveSupport::TestCase
  def call(path, status: 200, cache_control: "public, max-age=3600")
    app = ->(_env) { [status, { "cache-control" => cache_control }, ["body"]] }
    ImmutableAssets.new(app).call(Rack::MockRequest.env_for(path))
  end

  test "fingerprinted assets are cached for a year and marked immutable" do
    _status, headers, _body = call("/assets/tailwind-0716391e.css")
    assert_equal "public, max-age=31536000, immutable", headers["cache-control"]
  end

  test "a revalidation of an asset gets the same header" do
    _status, headers, _body = call("/assets/application-abc123.js", status: 304)
    assert_equal "public, max-age=31536000, immutable", headers["cache-control"]
  end

  test "other public files keep the shorter default" do
    %w[/icon.png /robots.txt /service-worker /offline /manifest.json /].each do |path|
      _status, headers, _body = call(path)
      assert_equal "public, max-age=3600", headers["cache-control"], path
    end
  end

  test "a missing asset is not cached" do
    _status, headers, _body = call("/assets/missing-123.js", status: 404, cache_control: "no-cache")
    assert_equal "no-cache", headers["cache-control"]
  end

  test "a path that only starts like assets is left alone" do
    _status, headers, _body = call("/assetsfoo/x.js")
    assert_equal "public, max-age=3600", headers["cache-control"]
  end
end

class ProductionAssetServingTest < ActiveSupport::TestCase
  test "production serves public files itself and marks assets immutable" do
    config = Rails.root.join("config/environments/production.rb").read
    assert_match(/config\.middleware\.insert_before ActionDispatch::Static, ImmutableAssets/, config)
    assert_match(/public_file_server\.headers = \{ "cache-control" => "public, max-age=#\{1\.hour\.to_i\}" \}/, config)
  end

  test "fly.toml has no statics block, which would bypass the app's headers" do
    assert_no_match(/^\[\[statics\]\]/, Rails.root.join("fly.toml").read)
  end
end
