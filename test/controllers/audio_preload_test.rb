require "test_helper"

# Learner players don't fetch any audio until play is pressed, so opening a
# lesson or the review on a slow connection or mobile data costs nothing (#317).
class AudioPreloadTest < ActionDispatch::IntegrationTest
  setup do
    @learner = users(:two)
    @lesson = lessons(:one)
    sign_in_as(@learner)
  end

  test "lesson word recordings load on play" do
    vocabulary_items(:dog).update!(audio_url: "https://abairt.test/madra.mp3")
    vocabulary_items(:house).audio.attach(io: StringIO.new("x"), filename: "teach.mp3", content_type: "audio/mpeg")

    get lesson_path(@lesson)

    assert_select "audio[src='https://abairt.test/madra.mp3'][preload=none][data-saved-speed]"
    assert_select "audio[src*='teach.mp3'][preload=none][data-saved-speed]"
  end

  test "the lesson's own audio loads on play" do
    block = lesson_blocks(:one)
    block.update!(block_type: "audio")
    block.file.attach(io: StringIO.new("x"), filename: "comhra.mp3", content_type: "audio/mpeg")

    get lesson_path(@lesson)

    assert_select "audio[src*='comhra.mp3'][preload=none][data-playback-target=audio]"
  end

  test "review word audio loads on play" do
    QuizQuestion.sync_for(@lesson)
    question = @lesson.quiz_questions.find_by(direction: "ga_en")
    question.source.update!(audio_url: "https://abairt.test/review.mp3")
    QuizReview.create!(user: @learner, quiz_question: question, box: 2, fsrs_state: 2, stability: 1.0,
                       difficulty: 5.0, times_correct: 2, last_reviewed_at: 2.days.ago, due_at: 1.hour.ago)

    get review_path

    assert_select "audio[src='https://abairt.test/review.mp3']"
    assert_select "audio[src='https://abairt.test/review.mp3']:not([preload=none])", count: 0
  end

  test "no learner player on a lesson preloads by default" do
    vocabulary_items(:dog).update!(audio_url: "https://abairt.test/madra.mp3")

    get lesson_path(@lesson)

    assert_select "audio[src]:not([preload])", count: 0
  end
end
