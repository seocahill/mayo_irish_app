class QuizReview < ApplicationRecord
  # Leitner box system: a correct answer promotes an item to the next box (longer
  # interval before it resurfaces); a wrong answer drops it back to box 1.
  INTERVALS = { 1 => 0, 2 => 1, 3 => 3, 4 => 7, 5 => 21 }.freeze
  MAX_BOX   = INTERVALS.keys.max
  KNOWN_BOX = 2 # legacy Leitner threshold, kept so the box column stays meaningful

  # Scheduling is FSRS (target retention 90%): stability is the number of days
  # until predicted recall falls to 90%. A word is "known" once it is in the
  # review state and that is at least a week, so one lucky answer isn't enough.
  KNOWN_STABILITY = 7.0
  REVIEW_STATE = Fsrs::State::REVIEW
  RATINGS = { again: Fsrs::Rating::AGAIN, hard: Fsrs::Rating::HARD,
              good: Fsrs::Rating::GOOD, easy: Fsrs::Rating::EASY }.freeze
  SCHEDULER = Fsrs::Scheduler.new.tap { |s| s.p.request_retention = 0.9 }.freeze

  belongs_to :user
  belongs_to :quiz_question

  validates :box, inclusion: { in: INTERVALS.keys }

  scope :known, -> { where(fsrs_state: REVIEW_STATE, stability: KNOWN_STABILITY..) }
  scope :due,   ->(time = Time.current) { where(due_at: ..time) }

  # Words the learner has already answered right by multiple choice move on to
  # "Say it" cards: recall aloud, reveal, then rate themselves.
  def self.say_it?(user, question)
    where(user: user, quiz_question: question).where(times_correct: 1..).exists?
  end

  def known?
    fsrs_state == REVIEW_STATE && stability >= KNOWN_STABILITY
  end

  # Cards due now, per lesson, for the given lessons (ids or a subquery).
  def self.due_counts_by_lesson(user, lesson_ids)
    due.where(user: user).joins(:quiz_question).merge(QuizQuestion.still_answerable)
       .where(quiz_questions: { lesson_id: lesson_ids })
       .group("quiz_questions.lesson_id").count
  end

  # An ORDER BY for due cards, lowest FSRS retrievability first: the cards most
  # likely to have been forgotten. Retrievability falls as the days since the
  # last review grow against the card's stability, so ordering by that ratio
  # (largest first) is the same order; nothing stored is changed. A card with no
  # review time or stability goes after those that have one.
  def self.most_forgotten_first(now: Time.current)
    Arel.sql(sanitize_sql_array([
      "(julianday(?) - julianday(quiz_reviews.last_reviewed_at)) / NULLIF(quiz_reviews.stability, 0) DESC NULLS LAST",
      now.utc.strftime("%Y-%m-%d %H:%M:%S.%6N")
    ]))
  end

  # Counts for the line under the review button: still to do today (including
  # anything overdue), due tomorrow, and due in the following days.
  def self.forecast_for(user, now: Time.current)
    # Exercise cards whose answer an editor removed are never shown, so not counted.
    scope = where(user: user).joins(:quiz_question).merge(QuizQuestion.still_answerable)
    tomorrow = (now.to_date + 1).all_day
    later = (now.to_date + 2).beginning_of_day..(now.to_date + 7).end_of_day
    { today: scope.due(now.end_of_day).count,
      tomorrow: scope.where(due_at: tomorrow).count,
      week: scope.where(due_at: tomorrow.begin..later.end).count }
  end

  ForecastDay = Data.define(:date, :count)

  # A learner's word cards (a word's meaning, and a noun's gender, plural and
  # genitive) coming back for review on each of the next `days` days, today
  # first. Today counts anything already overdue too. Only answerable cards in
  # lessons the learner can see, as Your words lists them. A noun's form cards
  # still count when the word itself has dropped off Your words (its English now
  # only a note), as Today's counts do. Read-only.
  def self.word_forecast_for(user, days: 7, today: Time.zone.today)
    daily_forecast(user, QuizQuestion.where(source_type: "VocabularyItem"), days: days, today: today)
  end

  # The same for a learner's phrase cards (a whole phrase, either way round),
  # as Your phrases lists them. Read-only.
  def self.phrase_forecast_for(user, days: 7, today: Time.zone.today)
    daily_forecast(user, QuizQuestion.phrase_cards, days: days, today: today)
  end

  def self.daily_forecast(user, cards, days:, today:)
    last = today + (days - 1)
    dues = where(user: user, due_at: ..last.in_time_zone.end_of_day)
             .joins(:quiz_question).merge(QuizQuestion.still_answerable).merge(cards)
             .where(quiz_questions: { lesson_id: Lesson.visible_to(user).select(:id) })
             .pluck(:due_at)
    counts = dues.map { |at| [ at.in_time_zone.to_date, today ].max }.tally
    (today..last).map { |date| ForecastDay.new(date: date, count: counts.fetch(date, 0)) }
  end
  private_class_method :daily_forecast

  # Apply an answer outcome (a rating of :again, :hard, :good or :easy, or just
  # correct/wrong from multiple choice), reschedule the next review with FSRS,
  # and log the answer. The Leitner box is still updated alongside.
  def record_answer(correct:, rating: nil)
    rating ||= correct ? :good : :again
    correct = rating != :again
    box_before = box
    now = Time.current

    info = SCHEDULER.repeat(fsrs_card, now.utc.to_datetime).fetch(RATINGS.fetch(rating))
    card = info.card
    self.stability = card.stability.to_f
    self.difficulty = card.difficulty.to_f
    self.fsrs_state = card.state
    self.due_at = card.due.to_time

    if correct
      self.box = [ box + 1, MAX_BOX ].min
      self.times_correct += 1
    else
      self.box = 1
      self.times_wrong += 1
    end
    self.last_reviewed_at = now

    transaction do
      save!
      ReviewLog.create!(user: user, quiz_question: quiz_question, prompt: quiz_question.prompt,
                        correct: correct, box_before: box_before, box_after: box,
                        answered_at: last_reviewed_at)
    end
  end

  private

  def fsrs_card
    card = Fsrs::Card.new
    card.state = fsrs_state
    card.stability = stability
    card.difficulty = difficulty
    # A row without a review time (never answered) is a new card.
    if last_reviewed_at
      card.last_review = last_reviewed_at.utc.to_datetime
      card.due = (due_at || last_reviewed_at).utc.to_datetime
    else
      card.state = Fsrs::State::NEW
    end
    card.reps = times_correct + times_wrong
    card.lapses = times_wrong
    card
  end
end
