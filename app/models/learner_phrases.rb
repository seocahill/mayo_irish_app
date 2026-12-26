# The whole phrases a learner knows and the ones on their way, lesson by lesson
# in course order, so the "phrases known" line on Today can be checked phrase
# by phrase. Known is the same bar as Milestones#phrase_strand: every card on
# the phrase (Irish to English and English to Irish) known, in review state
# with a week or more of stability. On its way is any phrase with a card in
# the learner's review that isn't known yet. Phrases never reviewed aren't
# listed, and only lessons the learner can see are listed. Read-only.
class LearnerPhrases
  Entry = Data.define(:phrase, :known)
  Group = Data.define(:lesson, :known, :learning, :total) do
    def known_count = known.size
    def learning_count = learning.size
  end

  def initialize(user)
    @user = user
  end

  def groups
    @groups ||= build_groups
  end

  def known_count = groups.sum(&:known_count)
  def learning_count = groups.sum(&:learning_count)

  private

  def lessons = Lesson.visible_to(@user)

  def phrase_cards = QuizQuestion.phrase_cards.where(lesson_id: lessons.select(:id))

  # [lesson_id, phrase_id] => how many cards the phrase has in the review.
  def cards
    @cards ||= phrase_cards.group(:lesson_id, :source_id).count
  end

  def reviews
    QuizReview.where(user: @user).joins(:quiz_question).merge(phrase_cards)
  end

  def build_groups
    started = reviews.group("quiz_questions.lesson_id", "quiz_questions.source_id").count
    return [] if started.empty?

    known = reviews.merge(QuizReview.known).group("quiz_questions.lesson_id", "quiz_questions.source_id").count
    phrases = Phrase.where(id: started.keys.map(&:last)).index_by(&:id)
    totals = cards.keys.map(&:first).tally
    by_lesson = started.keys.group_by(&:first)

    lessons.where(id: by_lesson.keys).ordered.map do |lesson|
      list = by_lesson[lesson.id].filter_map do |key|
        phrase = phrases[key.last]
        phrase && Entry.new(phrase: phrase, known: known[key].to_i >= cards[key])
      end.sort_by { |entry| [ entry.phrase.position, entry.phrase.id ] }
      Group.new(lesson: lesson, known: list.select(&:known), learning: list.reject(&:known), total: totals[lesson.id].to_i)
    end
  end
end
