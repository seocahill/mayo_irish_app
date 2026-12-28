require "test_helper"

class LearnerGapTest < ActiveSupport::TestCase
  setup do
    @learner = users(:two)
    QuizQuestion.sync_for(lessons(:one))
    @question = QuizQuestion.first
  end

  test "a first day has no gap and is not a return" do
    travel_to Time.zone.parse("2026-10-28 12:00") do
      answered(at: 1.hour.ago) # today's practice doesn't make a gap

      gap = LearnerGap.new(@learner)

      assert_nil gap.days
      assert_not gap.back_after_break?
    end
  end

  test "practice yesterday is no break" do
    travel_to Time.zone.parse("2026-10-28 12:00") do
      ListeningDay.add(@learner, 60, on: Date.new(2026, 10, 27))

      assert_equal 1, LearnerGap.new(@learner).days
      assert_not LearnerGap.new(@learner).back_after_break?
    end
  end

  test "four days away is a break, and it stays one for the rest of the day" do
    travel_to Time.zone.parse("2026-10-28 12:00") do
      answered(at: Time.zone.parse("2026-10-20 09:00"))
      SpeakingDay.add(@learner, 20, on: Date.new(2026, 10, 24))

      assert_equal 4, LearnerGap.new(@learner).days
      assert LearnerGap.new(@learner).back_after_break?

      answered(at: Time.current)
      ListeningDay.add(@learner, 300)
      assert LearnerGap.new(@learner).back_after_break?
    end
  end

  test "three days away is not yet a break" do
    travel_to Time.zone.parse("2026-10-28 12:00") do
      ListeningDay.add(@learner, 60, on: Date.new(2026, 10, 25))

      assert_not LearnerGap.new(@learner).back_after_break?
    end
  end

  test "an answer just after midnight counts on its Dublin day, not the UTC one" do
    travel_to Time.zone.parse("2026-07-05 12:00") do
      answered(at: Time.zone.parse("2026-07-01 00:30")) # 23:30 UTC on 30 June

      assert_equal 4, LearnerGap.new(@learner).days
    end
  end

  test "a turn in a chat or comhrá counts as practice" do
    travel_to Time.zone.parse("2026-10-28 12:00") do
      ListeningDay.add(@learner, 60, on: Date.new(2026, 10, 10))
      chat = @learner.chat_sessions.create!(lesson: lessons(:one), kind: :conversation)
      chat.chat_messages.create!(role: "user", content: "typed", created_at: Time.zone.parse("2026-10-26 20:00"))
      chat.chat_messages.create!(role: "assistant", content: "a reply", created_at: Time.zone.parse("2026-10-27 20:00"))

      assert_equal 2, LearnerGap.new(@learner).days
    end
  end

  test "only the learner's own practice counts" do
    travel_to Time.zone.parse("2026-10-28 12:00") do
      ListeningDay.add(@learner, 60, on: Date.new(2026, 10, 20))
      ListeningDay.add(users(:admin), 60, on: Date.new(2026, 10, 27))

      assert_equal 8, LearnerGap.new(@learner).days
    end
  end

  private

  def answered(at:)
    @learner.review_logs.create!(quiz_question: @question, prompt: "x", correct: true, box_before: 1, box_after: 1, answered_at: at)
  end
end
