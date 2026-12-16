require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  test "page_title is the app's name when a page sets no title" do
    assert_equal "Gaeilge Mhaigh Eo", page_title
  end

  test "page_title puts the page's own title before the app's name" do
    content_for :title, "Usage"
    assert_equal "Usage · Gaeilge Mhaigh Eo", page_title
  end

  test "irish_tag marks text as Irish and keeps other attributes" do
    html = irish_tag("bord", class: "font-semibold")

    assert_dom_equal %(<span class="font-semibold" lang="ga">bord</span>), html
  end

  test "irish_tag can use another element and escapes its text" do
    assert_dom_equal %(<p lang="ga">&lt;b&gt;</p>), irish_tag("<b>", :p)
  end

  test "irish_tag renders nothing for blank text" do
    assert_nil irish_tag(nil)
    assert_nil irish_tag("")
  end

  test "irish_tag's lang can't be overridden" do
    assert_includes irish_tag("bord", lang: "en"), %(lang="ga")
  end
end
