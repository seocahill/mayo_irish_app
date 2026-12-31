require "test_helper"

class QuizReviewTest < ActiveSupport::TestCase
  setup do
    @user = users(:two)
    QuizQuestion.sync_for(lessons(:one))
    @question = QuizQuestion.first
    @review = QuizReview.new(user: @user, quiz_question: @question)
  end

  test "one correct answer is not enough to count as known" do
    @review.record_answer(correct: true)
    assert_equal 2, @review.box
    assert_not @review.known?
    assert_equal 1, @review.times_correct
  end

  test "repeated correct answers at growing gaps reach known and cap the box" do
    6.times do
      @review.record_answer(correct: true)
      travel_to(@review.due_at + 1.minute)
    end
    assert_equal QuizReview::MAX_BOX, @review.box
    assert @review.known?
    assert_operator @review.stability, :>=, QuizReview::KNOWN_STABILITY
  ensure
    travel_back
  end

  test "a wrong answer drops the box to 1 and clears known status" do
    @review.update!(box: 4, fsrs_state: 2, stability: 20.0, difficulty: 5.0,
                    last_reviewed_at: 20.days.ago, due_at: 1.day.ago)
    assert @review.known?

    @review.record_answer(correct: false)
    assert_equal 1, @review.box
    assert_not @review.known?
    assert_equal 1, @review.times_wrong
    assert_operator @review.stability, :<, 20.0
  end

  test "an easy rating schedules further out than good" do
    good = QuizReview.new(user: @user, quiz_question: @question).tap { |r| r.record_answer(correct: true, rating: :good) }
    easy = QuizReview.new(user: users(:admin), quiz_question: @question).tap { |r| r.record_answer(correct: true, rating: :easy) }
    assert_operator easy.due_at, :>, good.due_at
  end

  test "legacy rows seeded from a box are scheduled from that stability" do
    @review.update!(box: 5, fsrs_state: 2, stability: 21.0, difficulty: 5.0,
                    last_reviewed_at: 21.days.ago, due_at: Time.current)
    assert @review.known?
    @review.record_answer(correct: true)
    assert_operator @review.due_at, :>, 21.days.from_now
  end

  test "forecast counts what is due today, tomorrow and this week" do
    @review.update!(box: 3, fsrs_state: 2, stability: 3.0, difficulty: 5.0, due_at: 1.hour.ago)
    other = QuizQuestion.where.not(id: @question.id).first
    QuizReview.create!(user: @user, quiz_question: other, box: 3, fsrs_state: 2, stability: 3.0,
                       difficulty: 5.0, due_at: 1.day.from_now.change(hour: 12))
    forecast = QuizReview.forecast_for(@user)
    assert_equal 1, forecast[:today]
    assert_equal 1, forecast[:tomorrow]
    assert_equal 1, forecast[:week]
  end

  test "due scope returns reviews whose due_at has passed" do
    @review.record_answer(correct: true)
    @review.update!(due_at: 1.hour.ago)
    assert_includes QuizReview.due, @review
  end

  test "an answer is logged with the box before and after" do
    assert_difference -> { ReviewLog.count }, 1 do
      @review.record_answer(correct: true)
    end

    log = ReviewLog.last
    assert_equal @user, log.user
    assert_equal @question, log.quiz_question
    assert_equal @question.prompt, log.prompt
    assert log.correct
    assert_equal [ 1, 2 ], [ log.box_before, log.box_after ]
  end

  test "a wrong answer is logged as a drop back to box 1" do
    3.times { @review.record_answer(correct: true) }
    @review.record_answer(correct: false)

    log = ReviewLog.order(:id).last
    assert_not log.correct
    assert_equal [ 4, 1 ], [ log.box_before, log.box_after ]
    assert_equal 4, ReviewLog.where(user: @user).count
  end

  test "logs survive when the question is removed" do
    @review.record_answer(correct: true)
    log = ReviewLog.last

    @question.destroy

    assert_nil log.reload.quiz_question
    assert log.prompt.present?
  end

  test "a row with no review time is treated as a new card" do
    @review.update!(fsrs_state: 2, stability: 5.0, difficulty: 5.0, last_reviewed_at: nil)
    assert_nothing_raised { @review.record_answer(correct: true) }
  end

  test "forecast ignores other users and counts tomorrow and the days after" do
    other = QuizQuestion.where.not(id: @question.id).first
    attrs = { box: 3, fsrs_state: 2, stability: 3.0, difficulty: 5.0 }
    QuizReview.create!(user: @user, quiz_question: @question, due_at: Date.current.tomorrow.end_of_day, **attrs)
    QuizReview.create!(user: @user, quiz_question: other, due_at: Date.current.tomorrow.tomorrow.beginning_of_day, **attrs)
    QuizReview.create!(user: users(:admin), quiz_question: other, due_at: Date.current.tomorrow.beginning_of_day, **attrs)
    forecast = QuizReview.forecast_for(@user)
    assert_equal 1, forecast[:tomorrow]
    assert_equal 2, forecast[:week] # tomorrow plus the days after
  end

  test "an exercise card whose answer was removed is not counted as due" do
    exercise = exercises(:one)
    exercise.update!(answer: "Dia dhuit")
    QuizQuestion.sync_for(lessons(:one))
    question = QuizQuestion.find_by!(source: exercise)
    QuizReview.create!(user: @user, quiz_question: question, due_at: 1.hour.ago, last_reviewed_at: 2.days.ago)

    assert_equal 1, QuizReview.forecast_for(@user)[:today]
    assert_equal({ lessons(:one).id => 1 }, QuizReview.due_counts_by_lesson(@user, [ lessons(:one).id ]))

    exercise.update!(answer: "")
    assert_equal 0, QuizReview.forecast_for(@user)[:today]
    assert_empty QuizReview.due_counts_by_lesson(@user, [ lessons(:one).id ])
    assert_equal 0, DailyPath.new(@user).due_count
  end

  test "most forgotten first: by days since review against stability, then unreviewed or zero-stability cards, ties by due date" do
    travel_to Time.zone.parse("2026-10-28 12:00") do
      a, b, c, d, e = QuizQuestion.order(:id).first(5)
      make = ->(q, **attrs) { QuizReview.create!(user: @user, quiz_question: q, box: 2, fsrs_state: 2, difficulty: 5.0, **attrs) }
      make.(a, stability: 10.0, last_reviewed_at: 5.days.ago, due_at: 5.days.ago) # 0.5
      make.(b, stability: 2.0, last_reviewed_at: 4.days.ago, due_at: 1.day.ago)   # 2.0
      make.(c, stability: 0.0, last_reviewed_at: 4.days.ago, due_at: 3.days.ago)  # no stability
      make.(d, stability: 3.0, last_reviewed_at: nil, due_at: 2.days.ago)         # never reviewed
      make.(e, stability: 1.0, last_reviewed_at: 2.days.ago, due_at: 2.hours.ago) # 2.0, due later than b

      order = QuizReview.where(user: @user).order(QuizReview.most_forgotten_first, :due_at).pluck(:quiz_question_id)

      assert_equal [ b, e, a, c, d ].map(&:id), order
    end
  end

  test "word forecast: word cards due on each of the next seven days, overdue counted today" do
    travel_to Time.zone.parse("2026-12-30 10:00") do
      dog = QuizQuestion.meaning_cards.where(source: vocabulary_items(:dog)).order(:id).to_a
      house = QuizQuestion.meaning_cards.find_by!(source: vocabulary_items(:house))
      water = QuizQuestion.meaning_cards.find_by!(source: vocabulary_items(:water))
      make = ->(q, due) { QuizReview.create!(user: @user, quiz_question: q, box: 2, fsrs_state: 2, stability: 3.0, due_at: due) }
      make.(dog.first, 3.days.ago)                           # overdue: today
      make.(dog.last, Time.zone.parse("2026-12-30 23:30"))   # later today
      make.(house, Time.zone.parse("2026-12-31 08:00"))      # tomorrow
      make.(water, Time.zone.parse("2027-01-06 00:10"))      # eighth day: not shown
      QuizReview.create!(user: users(:admin), quiz_question: house, box: 2, due_at: 1.hour.from_now)

      forecast = QuizReview.word_forecast_for(@user)

      assert_equal 7, forecast.size
      assert_equal Date.new(2026, 12, 30), forecast.first.date
      assert_equal Date.new(2027, 1, 5), forecast.last.date
      assert_equal [ 2, 1, 0, 0, 0, 0, 0 ], forecast.map(&:count)
    end
  end

  test "word forecast counts a noun's gender, plural and genitive cards, by the day they fall on in Irish summer time" do
    item = vocabulary_items(:dog)
    item.update!(part_of_speech: "noun", gender: "m", plural: "dog-pl", genitive: "dog-gen")
    QuizQuestion.sync_for(lessons(:one).reload)
    travel_to Time.zone.parse("2026-07-01 10:00") do
      cards = QuizQuestion.grammar_of_word_cards.where(source: item).index_by(&:direction)
      make = ->(q, due) { QuizReview.create!(user: @user, quiz_question: q, box: 2, due_at: due) }
      make.(cards.fetch("plural"), Time.zone.parse("2026-07-02 00:30"))   # 23:30 UTC on the 1st
      make.(cards.fetch("genitive"), Time.zone.parse("2026-07-07 23:30")) # 22:30 UTC, day seven
      make.(cards.fetch("gender"), Time.zone.parse("2026-07-03 09:00"))

      assert_equal [ 0, 1, 1, 0, 0, 0, 1 ], QuizReview.word_forecast_for(@user).map(&:count)

      item.update!(part_of_speech: nil)
      assert_equal [ 0, 1, 0, 0, 0, 0, 1 ], QuizReview.word_forecast_for(@user).map(&:count)
    end
  end

  test "word forecast leaves out exercise cards and cards in lessons the learner can't see" do
    exercise = exercises(:one)
    exercise.update!(answer: "Dia dhuit")
    QuizQuestion.sync_for(lessons(:one))
    QuizReview.create!(user: @user, quiz_question: QuizQuestion.find_by!(source: exercise), due_at: 1.hour.ago)
    QuizReview.create!(user: @user, quiz_question: QuizQuestion.meaning_cards.find_by!(source: vocabulary_items(:dog)), due_at: 1.hour.ago)

    assert_equal 1, QuizReview.word_forecast_for(@user).first.count

    lessons(:one).update!(published: false)
    assert_equal 0, QuizReview.word_forecast_for(@user).first.count
  end

  test "phrase forecast counts a learner's phrase cards by day, today including overdue ones" do
    lesson = lessons(:one)
    fine = lesson.phrases.create!(irish: "Tá sé go breá", english: "It is fine", position: 1)
    QuizQuestion.sync_for(lesson)
    travel_to Time.zone.parse("2026-12-30 10:00") do
      cards = QuizQuestion.phrase_cards.where(source: fine).to_a
      assert_equal 2, cards.size
      QuizReview.create!(user: @user, quiz_question: cards.first, box: 1, due_at: 2.days.ago)
      QuizReview.create!(user: @user, quiz_question: cards.last, box: 1, due_at: Time.zone.parse("2027-01-02 09:00"))
      QuizReview.create!(user: users(:admin), quiz_question: cards.first, box: 1, due_at: 1.hour.ago)
      QuizReview.create!(user: @user, quiz_question: QuizQuestion.meaning_cards.find_by!(source: vocabulary_items(:dog)),
                         box: 1, due_at: 1.hour.ago)

      forecast = QuizReview.phrase_forecast_for(@user)

      assert_equal Date.new(2026, 12, 30), forecast.first.date
      assert_equal [ 1, 0, 0, 1, 0, 0, 0 ], forecast.map(&:count), "word cards and other learners left out"
      assert_equal [ 1, 0, 0, 0, 0, 0, 0 ], QuizReview.word_forecast_for(@user).map(&:count), "phrase cards left out of words"

      lesson.update!(published: false)
      assert_equal [ 0 ] * 7, QuizReview.phrase_forecast_for(@user).map(&:count), "lessons the learner can't see"
    end
  end
end
