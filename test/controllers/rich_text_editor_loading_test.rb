require "test_helper"

# The rich-text editor (Lexxy, ~400 KB) is only for course editors. Learner
# pages must not download it; editor pages load it through the
# rich-text-editor Stimulus controller.
class RichTextEditorLoadingTest < ActionDispatch::IntegrationTest
  EDITOR_MODULES = %w[lexxy trix @rails/actiontext @rails/activestorage].freeze

  test "sign in does not preload the editor" do
    get new_session_path
    assert_response :success
    assert_no_editor_preloaded
  end

  test "today does not preload or import the editor" do
    sign_in_as(users(:two))
    get root_path
    assert_response :success
    assert_no_editor_preloaded
    assert_no_match(/import\s+["'](lexxy|trix|@rails\/actiontext)["']/, application_js)
  end

  test "lexxy stays in the import map so editor pages can import it" do
    get new_session_path
    import_map = JSON.parse(css_select("script[type=importmap]").first.text)
    assert import_map["imports"].key?("lexxy")
    assert import_map["imports"].key?("@rails/activestorage")
    assert_not import_map["imports"].key?("trix")
  end

  test "lesson notes, grammar sections and text blocks load the editor" do
    sign_in_as(users(:admin))
    [
      edit_lesson_path(lessons(:one)),
      edit_grammar_section_path(grammar_sections(:one)),
      edit_lesson_block_path(lesson_blocks(:one))
    ].each do |path|
      get path
      assert_response :success
      assert_select "lexxy-editor[data-controller~='rich-text-editor']", { minimum: 1 }, "#{path} should load the editor"
    end
  end

  private

  def assert_no_editor_preloaded
    preloads = css_select("link[rel=modulepreload]").map { |link| link["href"] }
    EDITOR_MODULES.map { |name| name.delete_prefix("@rails/") }.each do |name|
      assert preloads.none? { |href| href.include?("/#{name}") }, "#{name} should not be preloaded: #{preloads.grep(/#{name}/)}"
    end
  end

  def application_js
    Rails.root.join("app/javascript/application.js").read
  end
end
