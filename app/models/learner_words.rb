# The words a learner knows and the ones on their way, lesson by lesson in
# course order, so the "words known" number on Today can be checked word by
# word. Known is the same bar as Lesson.known_word_counts_for (every meaning
# card on the word known: review state, a week or more of stability); on its
# way is any word with a meaning card in the learner's review that isn't known
# yet. Words never reviewed aren't listed. Only lessons the learner can see are
# listed, so a lesson since unpublished drops out here (Today still counts its
# known words, so the two totals can differ by those). Read-only.
class LearnerWords
  Word = Data.define(:item, :known)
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

  # [lesson_id, source_id] => how many answerable meaning cards the word has.
  def cards
    @cards ||= QuizQuestion.meaning_cards.still_answerable.where(lesson_id: lessons.select(:id))
                           .group(:lesson_id, :source_id).count
  end

  def reviews
    QuizReview.where(user: @user).joins(:quiz_question).merge(QuizQuestion.meaning_cards.still_answerable)
              .where(quiz_questions: { lesson_id: lessons.select(:id) })
  end

  def build_groups
    started = reviews.group("quiz_questions.lesson_id", "quiz_questions.source_id").count
    known = reviews.merge(QuizReview.known).group("quiz_questions.lesson_id", "quiz_questions.source_id").count
    words = started.keys.select { |key| cards[key].to_i.positive? }
    return [] if words.empty?

    items = VocabularyItem.where(id: words.map(&:last)).index_by(&:id)
    totals = cards.keys.map(&:first).tally
    by_lesson = words.group_by(&:first)

    lessons.where(id: by_lesson.keys).ordered.map do |lesson|
      list = by_lesson[lesson.id].filter_map do |key|
        item = items[key.last]
        item && Word.new(item: item, known: known[key].to_i >= cards[key])
      end.sort_by { |word| [ word.item.position, word.item.id ] }
      Group.new(lesson: lesson, known: list.select(&:known), learning: list.reject(&:known), total: totals[lesson.id].to_i)
    end
  end
end
