require "test_helper"

# The lesson editor shows each grammar rule's example phrases, marks a rule
# that never comes back in review, and lets an admin add a phrase to it (#514).
class GrammarRulePhrasesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @admin = users(:admin)
    @rule = grammar_rules(:one)
    @lesson = @rule.lesson
  end

  test "an admin adds an example phrase to a rule, saved as typed, on the rule's lesson" do
    sign_in_as(@admin)

    assert_difference -> { @rule.phrases.count }, 1 do
      post grammar_rule_phrases_path(@rule), params: { phrase: { irish: "  Tá sé fuar.  ", english: "It is cold." } }
    end

    phrase = @rule.phrases.last
    assert_equal [ "Tá sé fuar.", "It is cold.", @lesson ], [ phrase.irish, phrase.english, phrase.lesson ]
    assert_redirected_to edit_lesson_path(@lesson, anchor: "phrases_grammar_rule_#{@rule.id}")
    assert_equal 'Example phrase added to "Grammar Rule One".', flash[:notice]
  end

  test "a blank English box is saved as no English, and the phrase shows in the lesson's history" do
    sign_in_as(@admin)

    post grammar_rule_phrases_path(@rule), params: { phrase: { irish: "Tá", english: "  " } }

    phrase = @rule.phrases.last
    assert_nil phrase.english
    version = PaperTrail::Version.where(item: phrase, event: "create").sole
    assert_equal @lesson.id, version.lesson_id

    get lesson_versions_path(@lesson)
    assert_response :success
    assert_match "Tá", response.body

    assert_difference -> { Phrase.count }, -1 do
      post lesson_version_undo_path(@lesson, version)
    end
  end

  test "a new phrase goes after the lesson's other phrases and leaves them alone" do
    existing = @lesson.phrases.create!(irish: "Sean", english: "Old", position: 7)
    sign_in_as(@admin)

    post grammar_rule_phrases_path(@rule), params: { phrase: { irish: "Nua", english: "New" } }

    assert_equal 8, @rule.phrases.last.position
    assert_equal [ "Sean", "Old", 7, nil ], existing.reload.values_at(:irish, :english, :position, :source_id)
  end

  test "without Irish nothing is saved and the editor says why" do
    sign_in_as(@admin)

    assert_no_difference -> { Phrase.count } do
      post grammar_rule_phrases_path(@rule), params: { phrase: { irish: "  ", english: "Only English" } }
    end
    assert_equal "Type the Irish for the example phrase.", flash[:alert]
  end

  test "learners and editors can't add phrases" do
    editor = User.create!(email_address: "editor@example.com", password: "password123", approved: true, editor: true)
    [ users(:two), editor ].each do |user|
      sign_in_as(user)
      assert_no_difference -> { Phrase.count } do
        post grammar_rule_phrases_path(@rule), params: { phrase: { irish: "Tá", english: "Is" } }
      end
      assert_redirected_to root_path
      delete session_path
    end
  end

  test "the editor marks a rule with no phrase that can be a card, until one is added" do
    sign_in_as(@admin)
    @rule.phrases.create!(lesson: @lesson, irish: "a" * 81, english: "too long")

    get edit_lesson_path(@lesson)

    assert_select "#grammar_rule_#{@rule.id} [data-test=not-in-review]", text: "Not in the review"
    assert_select "#phrases_grammar_rule_#{@rule.id} li", 1
    assert_select "#phrases_grammar_rule_#{@rule.id} [data-test=not-a-card]"
    assert_select "#phrases_grammar_rule_#{@rule.id} form[action=?]", grammar_rule_phrases_path(@rule)

    post grammar_rule_phrases_path(@rule), params: { phrase: { irish: "Tá sé fuar.", english: "It is cold." } }
    get edit_lesson_path(@lesson)

    assert_select "[data-test=not-in-review]", 0
    assert_select "#phrases_grammar_rule_#{@rule.id} li", 2
    assert_select "#phrases_grammar_rule_#{@rule.id} [lang=ga]", text: "Tá sé fuar."
  end

  test "a phrase that already has a card counts, even once it has grown too long" do
    phrase = @rule.phrases.create!(lesson: @lesson, irish: "Tá", english: "Is")
    QuizQuestion.sync_for(@lesson)
    phrase.update!(english: "b" * 81)
    sign_in_as(@admin)

    get edit_lesson_path(@lesson)

    assert_select "[data-test=not-in-review]", 0
    assert_select "#phrases_grammar_rule_#{@rule.id} [data-test=not-a-card]", 0
  end

  test "the rule's own phrases come before its sections'" do
    grammar_sections(:one).phrases.create!(lesson: @lesson, irish: "Roinn", english: "Section", position: 1)
    @rule.phrases.create!(lesson: @lesson, irish: "Riail", english: "Rule", position: 9)
    sign_in_as(@admin)

    get edit_lesson_path(@lesson)

    assert_equal [ "Riail", "Roinn" ], css_select("#phrases_grammar_rule_#{@rule.id} li [lang=ga]").map(&:text)
  end

  test "a section's phrase counts for its rule" do
    grammar_sections(:one).phrases.create!(lesson: @lesson, irish: "Tá", english: "Is")
    sign_in_as(@admin)

    get edit_lesson_path(@lesson)

    assert_select "[data-test=not-in-review]", 0
    assert_select "#phrases_grammar_rule_#{@rule.id} li", 1
  end
end
