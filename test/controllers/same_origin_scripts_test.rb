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

  test "sortable is vendored, pinned and only fetched by the lesson editor" do
    get new_session_path
    assert import_map.key?("sortablejs")
    assert_not preloads.any? { |href| href.include?("/sortablejs") }, "sortablejs should not be preloaded"
    assert Rails.root.join("vendor/javascript/sortablejs.js").read.include?("Sortable 1.15.6")
  end

  test "the lesson editor still has the reorderable block list" do
    sign_in_as(users(:admin))
    get edit_lesson_path(lessons(:one))
    assert_select "[data-controller~=blocks][data-blocks-reorder-url-value]"
  end

  private

  def import_map
    JSON.parse(css_select("script[type=importmap]").first.text)["imports"]
  end

  def preloads
    css_select("link[rel=modulepreload]").map { |link| link["href"] }
  end

  def assert_same_origin_scripts
    off_origin = (import_map.values + preloads + css_select("script[src]").map { |s| s["src"] })
      .reject { |url| url.start_with?("/") && !url.start_with?("//") }
    assert_empty off_origin, "scripts from another host: #{off_origin}"
  end
end
