require "test_helper"

class TodayMinutesTest < ActiveSupport::TestCase
  setup do
    @learner = users(:two)
    QuizQuestion.sync_for(lessons(:one))
    @question = QuizQuestion.first
    @chat = @learner.chat_sessions.create!(lesson: lessons(:one), kind: :conversation)
  end

  test "adds today's listening, speaking and answers" do
    travel_to Time.zone.parse("2026-10-28 12:00") do
      ListeningDay.add(@learner, 120)
      ListeningDay.add(@learner, 60, clip: true) # part of seconds already, not counted twice
      SpeakingDay.add(@learner, 30)
      @chat.chat_messages.create!(role: "user", content: "spoken", spoken_seconds: 30)
      8.times { answered } # 8 × 15 s = 2 minutes

      today = TodayMinutes.new(@learner)

      assert_equal 360, today.seconds
      assert_equal 6, today.minutes
    end
  end

  test "counts only today, in Dublin time, across midnight" do
    travel_to Time.zone.parse("2026-07-01 00:30") do # 23:30 UTC the night before
      answered(at: Time.zone.parse("2026-06-30 23:50"))
      @chat.chat_messages.create!(role: "user", content: "late", spoken_seconds: 25, created_at: Time.zone.parse("2026-06-30 23:59"))
      ListeningDay.add(@learner, 600, on: Date.new(2026, 6, 30))
      SpeakingDay.add(@learner, 30, on: Date.new(2026, 6, 30))
      4.times { answered(at: Time.zone.parse("2026-07-01 00:05")) }
      @chat.chat_messages.create!(role: "user", content: "early", spoken_seconds: 20, created_at: Time.zone.parse("2026-07-01 00:10"))

      assert_equal 80, TodayMinutes.new(@learner).seconds
    end
  end

  test "rounds down, and is done only once the picked minutes are reached" do
    travel_to Time.zone.parse("2026-10-28 12:00") do
      ListeningDay.add(@learner, 45)
      assert_equal 0, TodayMinutes.new(@learner).minutes

      ListeningDay.add(@learner, 554)
      today = TodayMinutes.new(@learner)

      assert_equal 9, today.minutes
      assert_not today.done?(10)
      assert today.done?(5)
      assert_not today.done?(nil)

      ListeningDay.add(@learner, 1)
      assert TodayMinutes.new(@learner).done?(10)
    end
  end

  test "only the learner's own activity" do
    travel_to Time.zone.parse("2026-10-28 12:00") do
      ListeningDay.add(users(:admin), 600)
      SpeakingDay.add(users(:admin), 30)
      users(:admin).review_logs.create!(quiz_question: @question, prompt: "x", correct: true, box_before: 1, box_after: 1,
                                        answered_at: Time.current)

      assert_equal 0, TodayMinutes.new(@learner).seconds
    end
  end

  test "agrees with Your weeks for a day's listening, speaking and answers, within 2 minutes" do
    travel_to Time.zone.parse("2026-10-26 18:00") do # a Monday, so the week is this one day
      ListeningDay.add(@learner, 410)
      ListeningDay.add(@learner, 95, clip: true)
      SpeakingDay.add(@learner, 25)
      @chat.chat_messages.create!(role: "user", content: "spoken", spoken_seconds: 28)
      13.times { answered }

      week = LearnerWeeks.new(@learner, weeks: 1).weeks.first
      from_weeks = week.minutes_listened + week.minutes_spoken + (week.answers * DailyPath::REVIEW_SECONDS_PER_CARD / 60.0)

      assert_in_delta from_weeks, TodayMinutes.new(@learner).minutes, 2
    end
  end

  private

  def answered(at: Time.current)
    @learner.review_logs.create!(quiz_question: @question, prompt: "x", correct: true, box_before: 1, box_after: 1, answered_at: at)
  end
end
