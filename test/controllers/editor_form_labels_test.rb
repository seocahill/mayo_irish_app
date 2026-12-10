require "test_helper"

# Every field on the lesson editors has a label tied to it (label[for]), so a
# screen reader names the field and tapping the label focuses it (WCAG 1.3.1,
# 4.1.2). Found by an axe-core pass over the editor pages (#378).
class EditorFormLabelsTest < ActionDispatch::IntegrationTest
  setup { sign_in_as(users(:admin)) }

  test "the new lesson form labels its number, title and position" do
    get new_lesson_path

    assert_each_field_labelled
    %w[lesson_number lesson_title lesson_position].each { |id| assert_select "label[for=?]", id }
  end

  test "the lesson editor labels its title and position" do
    get edit_lesson_path(lessons(:one))

    %w[lesson_title lesson_position].each do |id|
      assert_select "input##{id}"
      assert_select "label[for=?]", id
    end
  end

  test "the grammar section editor labels its heading field" do
    section = grammar_sections(:one)
    get edit_grammar_section_path(section)

    assert_each_field_labelled
    assert_select "label[for=?]", "grammar_section_#{section.id}_grammar_section_label"
  end

  test "each kind of block editor labels its fields" do
    block = lesson_blocks(:one)
    %w[image video embed pdf audio].each do |type|
      block.update_columns(block_type: type)
      get edit_lesson_block_path(block)

      assert_each_field_labelled
      assert_select "label[for=?]", "lesson_block_#{block.id}_lesson_block_caption"
    end
  end

  test "two blocks open for editing on one page don't share field ids" do
    first, second = lesson_blocks(:one), lessons(:one).lesson_blocks.create!(block_type: "embed", position: 99)
    lesson_blocks(:one).update_columns(block_type: "embed")

    ids = [ first, second ].flat_map do |block|
      get edit_lesson_block_path(block)
      css_select("turbo-frame textarea, turbo-frame input:not([type=hidden]):not([type=submit])").map { |field| field["id"] }
    end

    assert_equal ids.uniq, ids
  end

  private

  # Text, number, file fields and text areas; hidden fields, buttons and the
  # rich-text editor's own hidden input are left out.
  def assert_each_field_labelled
    fields = css_select("main textarea, main input:not([type=hidden]):not([type=submit]):not([type=checkbox])")
    assert fields.any?, "expected the form to have fields"
    fields.each do |field|
      assert field["id"].present?, "field #{field['name']} has no id"
      assert_select "label[for=?]", field["id"], { count: 1 }, "field #{field['name']} has no label"
    end
  end
end
