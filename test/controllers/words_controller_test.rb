require "test_helper"

class WordsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @learner = users(:two)
    @lesson = lessons(:one)
    QuizQuestion.sync_for(@lesson)
  end

  test "signed-out visitors are sent to sign in" do
    get words_path

    assert_redirected_to new_session_path
  end

  test "lists the learner's own known words and words on their way" do
    QuizQuestion.meaning_cards.where(source: vocabulary_items(:dog)).find_each do |q|
      QuizReview.create!(user: @learner, quiz_question: q, box: 3, fsrs_state: QuizReview::REVIEW_STATE, stability: 7.0)
    end
    QuizReview.create!(user: @learner, quiz_question: QuizQuestion.meaning_cards.find_by!(source: vocabulary_items(:house)),
                       box: 1, fsrs_state: 1, stability: 1.0)
    QuizQuestion.meaning_cards.where(source: vocabulary_items(:water)).find_each do |q|
      QuizReview.create!(user: users(:admin), quiz_question: q, box: 3, fsrs_state: QuizReview::REVIEW_STATE, stability: 7.0)
    end
    sign_in_as(@learner)

    get words_path

    assert_response :success
    assert_select "title", /Your words/
    assert_select "h1", "Your words"
    assert_select "h2 a[href=?]", lesson_path(@lesson), text: "Lesson 1: Lesson One"
    assert_select "h2", text: /1 of 4 known/
    assert_select "li", text: /madra\s+dog\s+Known/
    assert_select "li", text: /teach\s+house\s+On its way/
    assert_select "li span[lang=ga]", 2
    assert_select "li", text: /uisce/, count: 0
    assert_select "p", text: /1\s+word known/
    assert_select "p", text: /1\s+word on its way/
  end

  test "a noun's gender, plural and genitive show under it, as the course gives them" do
    item = vocabulary_items(:dog)
    item.update!(part_of_speech: "noun", gender: "f", plural: "dog-pl", genitive: "dog-gen")
    QuizQuestion.where(source: item).find_each do |q|
      known = q.direction != "genitive"
      QuizReview.create!(user: @learner, quiz_question: q, box: known ? 3 : 1, fsrs_state: known ? QuizReview::REVIEW_STATE : 1,
                         stability: known ? 7.0 : 1.0)
    end
    sign_in_as(@learner)

    get words_path

    assert_select "li li", 3
    assert_select "li li", text: /Gender:\s+Feminine\s+· known/
    assert_select "li li", text: /Plural:\s+dog-pl\s+· known/
    assert_select "li li", text: /Genitive:\s+dog-gen\s+· on its way/
    assert_select "li li span[lang=ga]", 2
    assert_select "li li span[aria-hidden=true]", 3

    item.update!(plural: "dog-pl2")
    get words_path
    assert_select "li li", text: /Plural:\s+dog-pl2\s+· known/
  end

  test "each word can be heard: an uploaded recording, then an Abairt one with its speaker, then the synthetic voice" do
    dog, house, water = vocabulary_items(:dog), vocabulary_items(:house), vocabulary_items(:water)
    dog.audio.attach(io: StringIO.new("0123456789"), filename: "madra.mp3", content_type: "audio/mpeg")
    house.update!(audio_url: "https://abair.ie/clips/teach.mp3", audio_credit: "Máire")
    [ dog, house, water ].each do |item|
      QuizReview.create!(user: @learner, quiz_question: QuizQuestion.meaning_cards.find_by!(source: item),
                         box: 1, fsrs_state: 1, stability: 1.0)
    end
    sign_in_as(@learner)

    with_abair_key { get words_path }

    assert_response :success
    assert_select "li", text: /madra/ do
      assert_select "[data-speaker-recording][data-pronounce-src-value=?]", rails_storage_proxy_path(dog.audio)
      assert_select "button.tap-icon[aria-label=?]", "Hear madra (recording)"
      assert_select "[data-synthetic-tag]", count: 0
    end
    assert_select "li", text: /teach/ do
      assert_select "[data-speaker-recording][data-pronounce-src-value=?]", "https://abair.ie/clips/teach.mp3"
      assert_select "button[aria-label=?]", "Hear teach, recorded by Máire"
      assert_select "[data-speaker-recording] span", text: "Máire"
      assert_select "[data-synthetic-tag]", count: 0
    end
    assert_select "li", text: /uisce/ do
      assert_select "[data-speaker-recording]", count: 0
      assert_select "[data-pronounce-src-value=?]", vocabulary_item_pronunciation_path(water)
      assert_select "button.tap-icon"
      assert_select "[data-synthetic-tag]", text: "Synthetic"
      assert_select "button[aria-label=?]", "Hear uisce (synthetic voice)"
    end
    assert_select "audio", count: 0
  end

  test "a word with no recording has no speaker button when the synthetic voice is not set up" do
    QuizReview.create!(user: @learner, quiz_question: QuizQuestion.meaning_cards.find_by!(source: vocabulary_items(:water)),
                       box: 1, fsrs_state: 1, stability: 1.0)
    sign_in_as(@learner)

    with_abair_key(nil) { get words_path }

    assert_select "li", text: /uisce/
    assert_select "[data-controller=pronounce]", count: 0
  end

  test "says how to start when nothing is in the review yet" do
    sign_in_as(@learner)

    get words_path

    assert_response :success
    assert_select "a[href=?]", lessons_path, text: "Pick a lesson"
    assert_select "ul li", text: /madra/, count: 0
  end

  test "Today links to Your words" do
    sign_in_as(@learner)

    get root_path

    assert_select "a[href=?]", words_path, text: "Your words"
  end

  test "shows how many word cards come back on each of the next seven days" do
    travel_to Time.zone.parse("2026-12-30 10:00") do
      QuizReview.create!(user: @learner, quiz_question: QuizQuestion.meaning_cards.find_by!(source: vocabulary_items(:dog)),
                         box: 1, fsrs_state: 1, stability: 1.0, due_at: 1.day.ago)
      QuizReview.create!(user: @learner, quiz_question: QuizQuestion.meaning_cards.find_by!(source: vocabulary_items(:house)),
                         box: 1, fsrs_state: 1, stability: 1.0, due_at: 2.days.from_now)
      sign_in_as(@learner)

      get words_path

      assert_select "h2#forecast-heading", "Coming back for review"
      assert_select "ol[aria-labelledby=forecast-heading] > li", 7
      assert_select "ol[aria-labelledby=forecast-heading] > li[aria-current=date]", 1
      assert_select "ol[aria-labelledby=forecast-heading] .sr-only", text: "Today: 1 word card due"
      assert_select "ol[aria-labelledby=forecast-heading] .sr-only", text: "Friday 1 January: 1 word card due"
      assert_select "ol[aria-labelledby=forecast-heading] .sr-only", text: "Thursday 31 December: 0 word cards due"
    end
  end

  test "no forecast before any word is in the review" do
    sign_in_as(@learner)

    get words_path

    assert_select "#forecast-heading", 0
  end
end
