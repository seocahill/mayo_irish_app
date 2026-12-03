require "test_helper"

class DialectSubstitutionTest < ActiveSupport::TestCase
  setup do
    @lesson = lessons(:one)
    @lesson.vocabulary_items.create!(irish: "deacair", english: "difficult", gender: "m")
    @pair = DialectSubstitution.create!(other_form: "deacair", mayo_form: "doiligh", other_source: "Ó Siadhail")
  end

  test "needs both forms" do
    assert_not DialectSubstitution.new(other_form: "x").valid?
    assert_not DialectSubstitution.new(mayo_form: "x").valid?
  end

  test "finds the other form in a lesson as a proposal and changes nothing" do
    hits = DialectSubstitution.hits_in(@lesson)

    assert_equal [ @pair ], hits.map(&:substitution)
    assert_match "deacair", hits.first.place
    assert_equal 1, @lesson.vocabulary_items.where(irish: "deacair").count
  end

  test "lists the lessons where each pair still turns up" do
    other = DialectSubstitution.create!(other_form: "nonesuch", mayo_form: "x")
    result = DialectSubstitution.lessons_by_pair

    assert_includes result[@pair], @lesson
    assert_empty result[other]
  end

  test "no pairs, no hits" do
    DialectSubstitution.delete_all

    assert_empty DialectSubstitution.hits_in(@lesson)
    assert_nil DialectSubstitution.prompt_note
  end

  test "prompt note names the Mayo form" do
    assert_match "deacair → doiligh", DialectSubstitution.prompt_note
  end

  test "forms are trimmed and each other form is listed once" do
    assert_equal "x", DialectSubstitution.create!(other_form: " x ", mayo_form: "y").other_form
    assert_not DialectSubstitution.new(other_form: "DEACAIR", mayo_form: "z").valid?
  end

  test "finds the other form in grammar text" do
    rule = @lesson.grammar_rules.create!(number: "9", title: "T", body: "Tá sé deacair.")
    DialectSubstitution.create!(other_form: "tá sé deacair", mayo_form: "m")

    assert(DialectSubstitution.hits_in(@lesson).any? { |h| h.place.include?("T") && h.substitution.other_form == "tá sé deacair" })
    assert rule.persisted?
  end

  test "finds the other form in exercises and phrases" do
    @lesson.exercises.create!(number: 1, prompt: "Is deacair an rud é", answer: nil)
    @lesson.phrases.create!(irish: "Tá sé deacair", english: "It is hard", notes: nil)

    places = DialectSubstitution.hits_in(@lesson).map(&:place)

    assert places.any? { |p| p.start_with?("Exercise") }
    assert places.any? { |p| p.start_with?("Phrase") }
  end

  test "finds the other form in the lesson's vocabulary notes, linking to them" do
    @lesson.update!(vocabulary_notes_content: "<p>Ná habair <em>deacair</em> anseo.</p>")

    hit = DialectSubstitution.hits_in(@lesson).find { |h| h.place == "Vocabulary notes" }

    assert hit
    assert_equal Rails.application.routes.url_helpers.edit_lesson_path(@lesson, anchor: "vocabulary-notes"), hit.path
    assert_match "deacair", @lesson.reload.vocabulary_notes_content.to_plain_text
  end

  test "lists a lesson whose only hit is in its vocabulary notes" do
    @lesson.vocabulary_items.destroy_all
    @lesson.update!(vocabulary_notes_content: "<p>Bhí an obair deacair.</p>")

    assert_includes DialectSubstitution.lessons_by_pair[@pair], @lesson
  end

  test "empty vocabulary notes add no hit" do
    @lesson.update!(vocabulary_notes_content: "")

    assert_not DialectSubstitution.hits_in(@lesson).any? { |h| h.place == "Vocabulary notes" }
  end

  test "vocabulary, exercise and intro hits link to their place on the lesson editor" do
    item = @lesson.vocabulary_items.find_by!(irish: "deacair")
    exercise = @lesson.exercises.create!(number: 7, prompt: "Is deacair é", answer: nil)
    @lesson.update!(intro_video_transcript: "Bhí sé deacair.")
    routes = Rails.application.routes.url_helpers

    paths = DialectSubstitution.hits_in(@lesson).to_h { |h| [ h.place.split(":").first, h.path ] }

    assert_equal routes.edit_lesson_path(@lesson, anchor: "vocabulary_item_#{item.id}"), paths["Vocabulary"]
    assert_equal routes.edit_lesson_path(@lesson, anchor: "exercise_#{exercise.id}"), paths["Exercise"]
    assert_equal routes.edit_lesson_path(@lesson, anchor: "lesson_intro_video_transcript"), paths["Intro transcript"]
  end

  test "an unsaved vocabulary row gets no link, since it has no id on the page" do
    @lesson.vocabulary_items.destroy_all
    @lesson.vocabulary_items.build(irish: "deacair", english: "difficult")

    hit = DialectSubstitution.hits_in(@lesson).find { |h| h.place.start_with?("Vocabulary") }

    assert hit
    assert_nil hit.path
  end
end
