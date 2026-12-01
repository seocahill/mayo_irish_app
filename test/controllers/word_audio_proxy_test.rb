require "test_helper"

# Uploaded word recordings come from a stable address on this site that
# browsers may keep, not a storage link that expires after five minutes (#318).
class WordAudioProxyTest < ActionDispatch::IntegrationTest
  setup do
    @learner = users(:two)
    @lesson = lessons(:one)
    @item = vocabulary_items(:house)
    @item.audio.attach(io: StringIO.new("0123456789"), filename: "teach.mp3", content_type: "audio/mpeg")
    sign_in_as(@learner)
  end

  test "the lesson word list plays uploaded recordings from the proxy address" do
    get lesson_path(@lesson)

    assert_select "audio[src=?]", rails_storage_proxy_path(@item.audio)
    assert_select "audio[src*='/rails/active_storage/blobs/redirect/']", count: 0
  end

  test "the daily review plays uploaded recordings from the proxy address" do
    QuizQuestion.sync_for(@lesson)
    question = @lesson.quiz_questions.find_by(direction: "ga_en", source: @item)
    QuizReview.create!(user: @learner, quiz_question: question, box: 2, fsrs_state: 2, stability: 1.0,
                       difficulty: 5.0, times_correct: 2, last_reviewed_at: 2.days.ago, due_at: 1.hour.ago)

    get review_path

    assert_select "audio[src=?]", rails_storage_proxy_path(@item.audio)
  end

  test "the whole recording is served with a cache-forever header" do
    get rails_storage_proxy_path(@item.audio)

    assert_response :success
    assert_equal "0123456789", response.body
    assert_includes response.headers["Cache-Control"], "public"
    assert_match(/max-age=\d{7,}/, response.headers["Cache-Control"])
    assert_equal "bytes", response.headers["Accept-Ranges"]
  end

  test "a byte range, as browsers ask for audio, is served and may be kept too" do
    get rails_storage_proxy_path(@item.audio), headers: { "Range" => "bytes=0-" }

    assert_response :partial_content
    assert_equal "0123456789", response.body
    assert_equal "bytes 0-9/10", response.headers["Content-Range"]
    assert_includes response.headers["Cache-Control"], "public"
    assert_includes response.headers["Cache-Control"], "immutable"
    assert_match(/max-age=\d{8}/, response.headers["Cache-Control"])
    # Chrome only keeps a partial response with a strong validator.
    assert_match(/\A"[^"]+"\z/, response.headers["ETag"], "a strong (not W/) ETag")
    assert_equal @item.audio.blob.created_at.httpdate, response.headers["Last-Modified"]
  end

  test "a range past the end is refused and not marked cacheable" do
    get rails_storage_proxy_path(@item.audio), headers: { "Range" => "bytes=999-" }

    assert_response :range_not_satisfiable
    assert_not_includes response.headers["Cache-Control"].to_s, "public"
    assert_nil response.headers["ETag"]
  end

  test "lesson-block audio (whole lessons, possibly large) still redirects to storage" do
    block = lesson_blocks(:one)
    block.update!(block_type: "audio")
    block.file.attach(io: StringIO.new("x"), filename: "comhra.mp3", content_type: "audio/mpeg")

    get lesson_path(@lesson)

    assert_select "audio[src*='/rails/active_storage/blobs/redirect/'][src*='comhra.mp3']"
  end

  test "a range for seeking returns just those bytes" do
    get rails_storage_proxy_path(@item.audio), headers: { "Range" => "bytes=4-6" }

    assert_response :partial_content
    assert_equal "456", response.body
  end
end
