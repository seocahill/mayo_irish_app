require "test_helper"

class PracticeDaysTest < ActiveSupport::TestCase
  setup do
    @learner = users(:two)
    QuizQuestion.sync_for(lessons(:one))
    @question = QuizQuestion.first
  end

  test "marks each of the last 28 days practised or not, from answers, listening, speaking and chat" do
    travel_to Time.zone.parse("2026-10-28 12:00") do # a Wednesday
      answered(at: Time.zone.parse("2026-10-28 08:00"))
      ListeningDay.add(@learner, 60, on: Date.new(2026, 10, 20))
      SpeakingDay.add(@learner, 10, on: Date.new(2026, 10, 12))
      chat = @learner.chat_sessions.create!(lesson: lessons(:one), kind: :conversation)
      chat.chat_messages.create!(role: "user", content: "dia dhuit", created_at: Time.zone.parse("2026-10-05 19:00"))
      chat.chat_messages.create!(role: "assistant", content: "a reply", created_at: Time.zone.parse("2026-10-06 19:00"))
      answered(at: Time.zone.parse("2026-09-30 12:00")) # 29 days ago: outside
      answered(at: Time.zone.parse("2026-10-01 00:30")) # the first day, 23:30 UTC on 30 September

      practice = PracticeDays.new(@learner)

      assert_equal 28, practice.days.size
      assert_equal [ Date.new(2026, 10, 1), Date.new(2026, 10, 28) ], [ practice.days.first.date, practice.days.last.date ]
      assert_equal [ Date.new(2026, 10, 1), Date.new(2026, 10, 5), Date.new(2026, 10, 12), Date.new(2026, 10, 20), Date.new(2026, 10, 28) ],
                   practice.days.select(&:practised).map(&:date)
      assert_equal 5, practice.count
    end
  end

  test "an answer just after midnight counts on its Dublin day" do
    travel_to Time.zone.parse("2026-07-10 12:00") do
      answered(at: Time.zone.parse("2026-07-01 00:30")) # 23:30 UTC on 30 June

      assert_equal [ Date.new(2026, 7, 1) ], PracticeDays.new(@learner).days.select(&:practised).map(&:date)
    end
  end

  test "practice late tonight counts today, not tomorrow" do
    travel_to Time.zone.parse("2026-10-28 23:45") do # 22:45 UTC, after the clocks went back
      answered(at: Time.zone.parse("2026-10-28 23:40"))

      assert PracticeDays.new(@learner).days.last.practised
    end
  end

  test "lays the days out in weeks, Monday first, padded before the first day and after today" do
    travel_to Time.zone.parse("2026-10-28 12:00") do # 1 October 2026 is a Thursday
      weeks = PracticeDays.new(@learner).weeks

      assert(weeks.all? { |week| week.size == 7 })
      assert_equal [ nil, nil, nil ], weeks.first.first(3)
      assert_equal Date.new(2026, 10, 1), weeks.first[3].date
      assert_equal Date.new(2026, 10, 28), weeks.last[2].date
      assert_equal [ nil ] * 4, weeks.last.last(4)
      assert_equal 28, weeks.flatten.compact.size
    end
  end

  test "an empty account has no days practised, and only the learner's own count" do
    ListeningDay.add(users(:admin), 60)

    practice = PracticeDays.new(@learner)

    assert_equal 0, practice.count
    assert_equal 28, practice.days.size
  end

  private

  def answered(at:)
    @learner.review_logs.create!(quiz_question: @question, prompt: "x", correct: true, box_before: 1, box_after: 1, answered_at: at)
  end
end
