require "test_helper"

class UsageReportTest < ActiveSupport::TestCase
  setup do
    QuizQuestion.sync_for(lessons(:one))
    @question = QuizQuestion.first
  end

  test "sums each week and works out who came back" do
    travel_to Time.zone.parse("2026-10-28 12:00") do
      answer(users(:two), at: 1.week.ago, correct: true)
      answer(users(:two), at: 1.hour.ago, correct: true)
      answer(users(:newcomer), at: 1.hour.ago, correct: false)
      answer(users(:newcomer), at: 2.hours.ago, correct: true)

      weeks = UsageReport.new.weeks
      this_week = weeks.last

      assert_equal UsageReport::WEEKS, weeks.size
      assert_equal Date.new(2026, 10, 26), this_week.starts_on
      assert_equal [ 2, 1, 100, 3, 67 ], [ this_week.active, this_week.returning, this_week.retention, this_week.answers, this_week.accuracy ]
      assert_equal [ 1, 1 ], [ weeks[-2].active, weeks[-2].answers ]
      assert_nil weeks.first.accuracy
    end
  end

  test "minutes spoken include recording yourself, and it counts as active" do
    travel_to Time.zone.parse("2026-10-28 12:00") do
      2.times { SpeakingDay.add(users(:two), 30) }
      SpeakingDay.add(users(:admin), 30)

      week = UsageReport.new.weeks.last

      assert_equal [ 1, 1 ], [ week.minutes_spoken, week.active ]
    end
  end

  test "playing a listening clip counts as active" do
    travel_to Time.zone.parse("2026-10-28 12:00") do
      ListeningDay.add_clip(users(:two), 30)

      assert_equal 1, UsageReport.new.weeks.last.active
    end
  end

  test "leaves out admins" do
    travel_to Time.zone.parse("2026-10-28 12:00") do
      answer(users(:admin), at: 1.hour.ago, correct: true)

      assert_equal 0, UsageReport.new.weeks.last.answers
    end
  end

  test "counts lessons started and lessons-only activity as active" do
    travel_to Time.zone.parse("2026-10-28 12:00") do
      LessonVisit.record(user: users(:two), lesson: lessons(:one))

      week = UsageReport.new.weeks.last

      assert_equal 1, week.lessons_started
      assert_equal 1, week.active
    end
  end

  test "days practised is the median of distinct practice days per learner that week" do
    travel_to Time.zone.parse("2026-10-30 12:00") do # a Friday
      answer(users(:two), at: 4.days.ago, correct: true) # Monday
      answer(users(:two), at: 3.days.ago, correct: true) # Tuesday
      answer(users(:two), at: 3.days.ago + 1.hour, correct: true) # same Tuesday
      ListeningDay.add(users(:two), 60, on: Date.new(2026, 10, 29))
      SpeakingDay.add(users(:newcomer), 30)
      answer(users(:admin), at: 1.day.ago, correct: true)

      weeks = UsageReport.new.weeks

      assert_equal 2, weeks.last.days_practised # median of [3, 1]
      assert_nil weeks.first.days_practised
    end
  end

  test "days practised averages the middle two for an even count of learners" do
    travel_to Time.zone.parse("2026-10-30 12:00") do
      [ 0, 1, 2 ].each { |i| answer(users(:two), at: i.days.ago, correct: true) }
      SpeakingDay.add(users(:newcomer), 30)

      assert_equal 2, UsageReport.new.weeks.last.days_practised
    end
  end

  test "a median between two whole numbers keeps its half" do
    travel_to Time.zone.parse("2026-10-30 12:00") do
      [ 0, 1 ].each { |i| answer(users(:two), at: i.days.ago, correct: true) }
      SpeakingDay.add(users(:newcomer), 30)

      assert_equal 1.5, UsageReport.new.weeks.last.days_practised
    end
  end

  test "opening a lesson alone is activity but not a practice day" do
    travel_to Time.zone.parse("2026-10-30 12:00") do
      LessonVisit.record(user: users(:two), lesson: lessons(:one))

      week = UsageReport.new.weeks.last

      assert_equal 1, week.active
      assert_nil week.days_practised
    end
  end

  test "listening minutes are summed by the week of the day listened" do
    travel_to Time.zone.parse("2026-10-30 12:00") do
      ListeningDay.add(users(:two), 90, on: Date.new(2026, 10, 27))
      ListeningDay.add_clip(users(:newcomer), 30)
      ListeningDay.add(users(:two), 600, on: Date.new(2026, 10, 25)) # the Sunday before
      ListeningDay.add(users(:admin), 600)

      weeks = UsageReport.new.weeks

      assert_equal 2, weeks.last.minutes_listened
      assert_equal 10, weeks[-2].minutes_listened
    end
  end

  test "new learners back within 7 days count another practice day within a week of the first" do
    travel_to Time.zone.parse("2026-10-30 12:00") do
      answer(users(:two), at: 17.days.ago, correct: true)   # first day: Tuesday 13 October
      answer(users(:two), at: 12.days.ago, correct: true)   # back on the 18th, within a week
      answer(users(:newcomer), at: 16.days.ago, correct: true) # first day: Wednesday 14 October
      answer(users(:newcomer), at: 16.days.ago + 2.hours, correct: true) # same day doesn't count
      answer(users(:newcomer), at: 2.days.ago, correct: true) # back, but after more than a week

      weeks = UsageReport.new.weeks
      week = weeks.find { |w| w.starts_on == Date.new(2026, 10, 12) }

      assert_equal [ 2, 1 ], [ week.new_learners, week.new_back ]
      assert_equal 0, weeks.last.new_learners
    end
  end

  test "a learner who practised before the weeks shown is not new" do
    travel_to Time.zone.parse("2026-10-30 12:00") do
      answer(users(:two), at: 20.weeks.ago, correct: true)
      answer(users(:two), at: 1.hour.ago, correct: true)
      answer(users(:two), at: 1.day.ago, correct: true)

      assert_equal 0, UsageReport.new.weeks.sum(&:new_learners)
    end
  end

  test "a chat turn counts as a practice day" do
    travel_to Time.zone.parse("2026-10-30 12:00") do
      users(:two).chat_sessions.create!(lesson: lessons(:one), kind: :tutor).chat_messages.create!(role: "user", content: "dia dhuit")

      week = UsageReport.new.weeks.last

      assert_equal [ 1, 1, 0 ], [ week.days_practised, week.new_learners, week.new_back ]
    end
  end

  test "shows how many opened each curriculum lesson and went on to its quiz" do
    lesson = lessons(:one)
    lesson.update!(lesson_type: "curriculum", published: true)
    LessonVisit.record(user: users(:two), lesson: lesson)
    LessonVisit.record(user: users(:newcomer), lesson: lesson)
    QuizReview.create!(user: users(:two), quiz_question: @question, box: 2, due_at: 1.day.from_now)

    stage = UsageReport.new.stages.find { |s| s.lesson == lesson }

    assert_equal [ 2, 1 ], [ stage.opened, stage.quizzed ]
  end

  private

  def answer(user, at:, correct:)
    ReviewLog.create!(user: user, quiz_question: @question, answered_at: at, correct: correct,
                      box_before: 1, box_after: 2, prompt: "x")
  end
end
