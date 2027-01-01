require "test_helper"

# Editors (course designers who aren't admins) can open the Course tools page,
# its read-only reports, draft lessons and the editors' guide; everything that
# changes the course or shows learners stays admin-only (#455).
class EditorCourseDesignTest < ActionDispatch::IntegrationTest
  REPORTS = %i[
    where_taught_path abairt_usage_path repeated_words_path hard_words_path hard_phrases_path hard_exercises_path
    hard_genders_path hard_noun_forms_path hard_clips_path hard_recordings_path
  ].freeze

  setup do
    @editor = users(:two)
    @editor.update!(editor: true)
  end

  test "editors see the course tools page with the read-only reports only" do
    sign_in_as(@editor)

    get course_tools_path

    assert_response :success
    assert_select "p.eyebrow", text: "For editors"
    REPORTS.each { |path| assert_select "#course-tools a[href='#{send(path)}']" }
    [ vocabulary_gaps_path, course_proposals_path, dialect_substitutions_path, usage_path, learners_path,
      flagged_replies_path, learner_questions_path ].each do |path|
      assert_select "#course-tools a[href='#{path}']", count: 0
    end
    assert_select "[data-waiting]", count: 0
  end

  test "editors don't get the Abairt recordings or open slots cards" do
    item = vocabulary_items(:dog)
    item.recording_suggestions.create!(abairt_entry_id: 1, irish: item.irish, audio_url: "https://clips.test/1",
                                       speaker_name: "Speaker", check_passed: true)
    draft = Lesson.create!(number: 901, title: "Draft", position: 901, published: false)
    draft.lesson_slots.create!(slot_type: "dialogue", spec: "At the shop")
    sign_in_as(@editor)

    get course_tools_path

    assert_select "#course-tools a[href='#{lesson_recording_suggestions_path(lessons(:one))}']", count: 0
    assert_select "#course-tools a[href='#{edit_lesson_path(draft)}']", count: 0
  end

  test "editors can open every read-only report" do
    sign_in_as(@editor)

    REPORTS.each do |path|
      get send(path)
      assert_response :success, "#{path} should open for editors"
    end
  end

  test "the reports show editors no edit links" do
    lesson = lessons(:one)
    QuizQuestion.sync_for(lesson)
    item = vocabulary_items(:dog)
    question = lesson.quiz_questions.find_by!(source: item, direction: "ga_en")
    3.times do
      ReviewLog.create!(user: users(:two), quiz_question: question, prompt: question.prompt, correct: false,
                        answered_at: 1.day.ago, box_before: 1, box_after: 1)
    end
    sign_in_as(@editor)

    get hard_words_path
    assert_select "#hard-word-#{item.id}" do
      assert_select "a[href='#{lesson_path(lesson)}']"
      assert_select "a[href='#{edit_lesson_path(lesson)}']", count: 0
    end

    get where_taught_path(q: "madra")
    assert_select "#where-taught-item-#{item.id}" do
      assert_select "a[href='#{lesson_path(lesson)}']"
      assert_select "a[href='#{edit_lesson_path(lesson)}']", count: 0
    end
  end

  test "admins still get the edit links" do
    sign_in_as(users(:admin))

    get where_taught_path(q: "madra")

    assert_select "#where-taught-item-#{vocabulary_items(:dog).id} a[href='#{edit_lesson_path(lessons(:one))}']"
  end

  test "pages that change the course or show learners stay admin-only" do
    sign_in_as(@editor)

    [ vocabulary_gaps_path, course_proposals_path, dialect_substitutions_path, usage_path, learners_path,
      flagged_replies_path, learner_questions_path, edit_lesson_path(lessons(:one)), edit_exercise_path(exercises(:one)),
      lesson_listening_clips_path(lessons(:one)), lesson_recording_suggestions_path(lessons(:one)) ].each do |path|
      get path
      assert_response :redirect, "#{path} should stay admin-only"
    end
  end

  test "the lessons page links editors to course tools, and nothing else of the admin's" do
    sign_in_as(@editor)

    get lessons_path

    assert_select "a[href='#{course_tools_path}']"
    assert_select "a[href='#{learners_path}']", count: 0
    assert_select "a[href='#{new_lesson_path}']", count: 0
  end

  test "editors can read a draft lesson; learners can't" do
    draft = Lesson.create!(number: 9300, title: "Draft Lesson", position: 9300, published: false)

    sign_in_as(@editor)
    get lesson_path(draft)
    assert_response :success

    sign_in_as(users(:one).tap { |u| u.update!(approved: true) })
    get lesson_path(draft)
    assert_redirected_to root_path
  end

  test "an editor reading a draft records no visit and gets no learner or admin buttons" do
    draft = Lesson.create!(number: 9301, title: "Draft Lesson", position: 9301, published: false)
    draft.vocabulary_items.create!(irish: "focal", english: "word")
    sign_in_as(@editor)

    assert_no_difference -> { LessonVisit.count } do
      get lesson_path(draft)
    end

    assert_select "[data-test=draft-for-editors]"
    [ lesson_quiz_path(draft), lesson_conversation_path(draft), lesson_chat_path(draft), edit_lesson_path(draft),
      lesson_path(draft, preview: 1) ].each do |path|
      assert_select "a[href='#{path}']", count: 0
    end
  end

  test "an editor on a published lesson gets the usual learner buttons and a visit" do
    sign_in_as(@editor)

    assert_difference -> { LessonVisit.count } do
      get lesson_path(lessons(:one))
    end

    assert_select "a[href='#{lesson_quiz_path(lessons(:one))}']"
    assert_select "[data-test=draft-for-editors]", count: 0
  end

  test "hidden clips in Where is it taught aren't links for editors" do
    clip = ListeningClip.create!(vocabulary_item: vocabulary_items(:dog), abairt_entry_id: 7, irish: "one madra two",
                                 english: "a phrase", audio_url: "https://clips.test/7", word_count: 3, status: "hidden")
    sign_in_as(@editor)

    get where_taught_path(q: "madra")

    assert_select "a[href='#{listening_clip_path(clip)}']", count: 0
    assert_select "span[lang=ga]", text: "one madra two"
  end

  test "editors get the editors' part of the guide" do
    sign_in_as(@editor)

    get guide_path

    assert_select "#editors h2", text: "For editors"
  end

  test "an editor not yet let into the beta gets none of it" do
    @editor.update!(approved: false)
    sign_in_as(@editor)

    get course_tools_path
    assert_redirected_to pending_approval_path

    get guide_path
    assert_select "#editors", count: 0
  end
end
