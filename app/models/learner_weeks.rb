# One learner's activity week by week, newest first: for their admin page, and
# for the learner's own Your weeks page.
class LearnerWeeks
  Week = Data.define(:starts_on, :answers, :correct, :clips, :minutes_spoken, :minutes_listened, :new_words, :new_phrases) do
    def quiet? = answers.zero? && clips.zero? && minutes_spoken.zero? && minutes_listened.zero?
  end

  def initialize(user, weeks: 8)
    @user = user
    @starts = Array.new(weeks) { |n| n.weeks.ago.to_date.beginning_of_week }
  end

  def weeks = @starts.map { |starts_on| week_starting(starts_on) }

  private

  attr_reader :user

  def week_starting(starts_on)
    answered = answers.fetch(starts_on, [])
    Week.new(starts_on: starts_on, answers: answered.size, correct: answered.count(true),
             clips: clips.fetch(starts_on, 0), minutes_spoken: seconds_spoken[starts_on].fdiv(60).round,
             minutes_listened: seconds_listened[starts_on].fdiv(60).round, new_words: new_words.fetch(starts_on, 0),
             new_phrases: new_phrases.fetch(starts_on, 0))
  end

  def range = (@starts.last.beginning_of_day..)

  def answers
    @answers ||= user.review_logs.where(answered_at: range).pluck(:answered_at, :correct)
                     .group_by { |at, _| week_of(at) }.transform_values { |rows| rows.map(&:last) }
  end

  def clips
    @clips ||= user.listens.where(created_at: range).pluck(:created_at).map { |at| week_of(at) }.tally
  end

  # New course words practised: the week of the learner's first ever answer on
  # a word's meaning (either direction, lesson quiz or daily review). Words
  # known can't be dated from the log, so this counts words first practised. A
  # word taught in two lessons is two words, and one whose cards were pruned and
  # rebuilt can count again; fine for a learner's own rough tally.
  def new_words = @new_words ||= first_practised(QuizQuestion.meaning_cards)

  # New phrases practised, the same way: the week of the first answer on either
  # of a phrase's cards.
  def new_phrases = @new_phrases ||= first_practised(QuizQuestion.where(source_type: "Phrase", direction: QuizQuestion::DIRECTIONS))

  def first_practised(cards)
    user.review_logs.joins(:quiz_question).merge(cards)
        .group("quiz_questions.source_id")
        .having("MIN(review_logs.answered_at) >= ?", range.begin)
        .minimum(:answered_at).values.map { |at| week_of(at) }.tally
  end

  # Comhrá turns and recording yourself together.
  def seconds_spoken
    @seconds_spoken ||= (ChatMessage.spoken_by(user).where(created_at: range).pluck(:created_at, :spoken_seconds) +
                         user.speaking_days.where(day: @starts.last..).pluck(:day, :seconds))
                        .each_with_object(Hash.new(0)) { |(at, seconds), sums| sums[week_of(at)] += seconds }
  end

  def seconds_listened
    @seconds_listened ||= user.listening_days.where(day: @starts.last..).pluck(:day, :seconds)
                              .each_with_object(Hash.new(0)) { |(day, seconds), sums| sums[week_of(day)] += seconds }
  end

  def week_of(time) = time.to_date.beginning_of_week
end
