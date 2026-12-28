require "test_helper"

class WeeksControllerTest < ActionDispatch::IntegrationTest
  setup do
    @learner = users(:two)
    QuizQuestion.sync_for(lessons(:one))
  end

  test "signed-out visitors are sent to sign in" do
    get weeks_path

    assert_redirected_to new_session_path
  end

  test "shows the learner's own last eight weeks, this week first" do
    travel_to Time.zone.parse("2026-11-18 12:00") do
      question = QuizQuestion.first
      3.times { |n| @learner.review_logs.create!(quiz_question: question, prompt: "teach", correct: n < 2, box_before: 1, box_after: 1, answered_at: Time.current) }
      ListeningDay.add(@learner, 300, on: Date.new(2026, 11, 10))
      users(:one).review_logs.create!(quiz_question: question, prompt: "teach", correct: true, box_before: 1, box_after: 1, answered_at: 1.week.ago)
      ListeningDay.add(users(:one), 600, on: Date.new(2026, 11, 3))
      other_chat = users(:one).chat_sessions.create!(lesson: lessons(:one), kind: :conversation)
      2.times { other_chat.chat_messages.create!(role: "user", content: "spoken", spoken_seconds: 30) }
      sign_in_as(@learner)

      get weeks_path

      assert_response :success
      assert_select "h1", "Your weeks"
      assert_select "ol[aria-labelledby=weeks-heading] > li", 8
      assert_select "ol > li:first-child h2", "This week"
      assert_select "ol > li:first-child", text: /review answers\s+3\s+2 right/
      assert_select "ol > li:nth-child(2) h2", /Week of/
      assert_select "ol > li:nth-child(2)", text: /minutes listened\s+5\b/
      assert_select "ol > li:nth-child(2)", text: /review answers\s+0\b/
      assert_select "ol > li:nth-child(3)", text: /A quiet week/
      assert_select "ol > li:first-child", text: /minutes spoken\s+0\b/
      assert_select "ol > li:first-child p", text: "1 new word practised"
      assert_select "ol > li:nth-child(2) p", text: /new words? practised/, count: 0
      assert_select "ol > li:first-child dd.stat-figure", 3
    end
  end

  test "says how many new phrases were practised in a week that had some" do
    travel_to Time.zone.parse("2026-11-18 12:00") do
      phrase = lessons(:one).phrases.create!(irish: "Tá sé go breá", english: "It is fine")
      QuizQuestion.sync_for(lessons(:one))
      QuizQuestion.where(source: phrase).each do |question|
        @learner.review_logs.create!(quiz_question: question, prompt: phrase.irish, correct: true, box_before: 1, box_after: 1, answered_at: Time.current)
      end
      sign_in_as(@learner)

      get weeks_path

      assert_select "ol > li:first-child p", text: "1 new phrase practised"
      assert_select "ol > li:first-child p", text: /new words? practised/, count: 0
      assert_select "ol > li:nth-child(2) p", text: /new phrases? practised/, count: 0
    end
  end

  test "shows the last four weeks as a calendar of days practised, with no streak" do
    travel_to Time.zone.parse("2026-10-28 12:00") do
      ListeningDay.add(@learner, 60, on: Date.new(2026, 10, 20))
      SpeakingDay.add(@learner, 10)
      sign_in_as(@learner)

      get weeks_path

      assert_select "h2#days-heading", "The last four weeks"
      assert_select "ol[aria-labelledby=days-heading] > li .sr-only", 28
      assert_select "ol[aria-labelledby=days-heading] > li .sr-only", text: "Tuesday 20 October: practised"
      assert_select "ol[aria-labelledby=days-heading] > li .sr-only", text: "Wednesday 28 October: practised"
      assert_select "ol[aria-labelledby=days-heading] > li .sr-only", text: "Monday 19 October: not practised"
      assert_select "ol[aria-labelledby=days-heading] > li[aria-current=date] .sr-only", text: "Wednesday 28 October: practised"
      assert_select "li[aria-current]", 1
      assert_select "#practice-count", "You practised on 2 of the last 28 days."
      assert_no_match(/streak/i, response.body)
    end
  end

  test "a learner who hasn't practised yet sees where the days will fill in" do
    sign_in_as(@learner)

    get weeks_path

    assert_select "#practice-count", "The days you practise will fill in here."
  end

  test "Today links to Your weeks under So far" do
    sign_in_as(@learner)

    get root_path

    assert_select "section[aria-labelledby=progress-heading] a[href=?]", weeks_path, text: "Your weeks"
  end
end
