require "test_helper"

# Learner pages load scripts only from our own address: no third-party CDN sees
# learners' visits, there is no extra DNS and TLS handshake on a slow
# connection, and the service worker (same-origin only) can keep them offline.
class SameOriginScriptsTest < ActionDispatch::IntegrationTest
  test "sign in, today and a lesson load scripts only from our own address" do
    get new_session_path
    assert_same_origin_scripts

    sign_in_as(users(:two))
    [root_path, lesson_path(lessons(:one))].each do |path|
      get path
      assert_response :success
      assert_same_origin_scripts
    end
  end

  test "sortable is vendored at the pinned version and not preloaded" do
    get new_session_path
    assert_not preloads.any? { |href| href.include?("/sortablejs") }, "sortablejs should not be preloaded"
    pinned = Rails.root.join("config/importmap.rb").read[/^pin "sortablejs".*# @(\S+)$/, 1]
    assert pinned, "the sortablejs pin should carry its version (# @x.y.z)"
    assert_includes Rails.root.join("vendor/javascript/sortablejs.js").read.lines.first(3).join, "Sortable #{pinned}"
  end

  test "the lesson editor has the reorderable block list and resolves sortable locally" do
    sign_in_as(users(:admin))
    get edit_lesson_path(lessons(:one))
    assert_select "[data-controller~=blocks][data-blocks-reorder-url-value]"
    assert_match %r{\A/assets/sortablejs-\h+\.js\z}, import_map["sortablejs"]
  end

  private

  def import_map
    JSON.parse(css_select("script[type=importmap]").first.text)["imports"]
  end

  # Every address in the import map, including any scoped pins.
  def import_map_urls
    map = JSON.parse(css_select("script[type=importmap]").first.text)
    map.fetch("imports", {}).values + map.fetch("scopes", {}).values.flat_map(&:values)
  end

  def preloads
    css_select("link[rel=modulepreload]").map { |link| link["href"] }
  end

  def assert_same_origin_scripts
    off_origin = (import_map_urls + preloads + css_select("script[src]").map { |s| s["src"] })
      .reject { |url| url.start_with?("/") && !url.start_with?("//") }
    assert_empty off_origin, "scripts from another host: #{off_origin}"
  end
end
