# Read-only report for course designers: the plural and genitive cards (the
# word to the form the course gives, see QuizQuestion.sync_noun_forms) that
# learners most often rate Again in the daily review, hardest first. A form
# card is self-rated, so Again is the learner's own word that they couldn't
# produce it. One row per card, so a word's plural and genitive are listed
# apart; a full tie lists the genitive before the plural. Same rules as
# HardWords: approved learners only (not admins), the last DAYS days, at
# least MIN_ANSWERS answers.
class HardNounForms
  DAYS = HardWords::DAYS
  MIN_ANSWERS = HardWords::MIN_ANSWERS
  LIMIT = HardWords::LIMIT

  Row = Data.define(:item, :direction, :answers, :misses, :learners) do
    def miss_percent = (misses * 100.0 / answers).round

    # The form the word list gives now. Removing a form deletes its card, so
    # its answers drop out of the report; editing it keeps the card and its
    # history, shown beside the new form.
    def form = item.public_send(direction)
  end

  # limit: nil lists every row (the MCP tool filters by lesson first).
  def initialize(now: Time.current, limit: LIMIT)
    @since = now - DAYS.days
    @limit = limit
  end

  def rows
    @rows ||= build_rows
  end

  private

  def build_rows
    stats = logs.group("quiz_questions.source_id", "quiz_questions.direction")
                .having("COUNT(*) >= ? AND SUM(CASE WHEN review_logs.correct THEN 0 ELSE 1 END) > 0", MIN_ANSWERS)
                .pluck(Arel.sql("quiz_questions.source_id"), Arel.sql("quiz_questions.direction"), Arel.sql("COUNT(*)"),
                       Arel.sql("SUM(CASE WHEN review_logs.correct THEN 0 ELSE 1 END)"),
                       Arel.sql("COUNT(DISTINCT CASE WHEN review_logs.correct THEN NULL ELSE review_logs.user_id END)"))
    items = VocabularyItem.where(id: stats.map(&:first)).includes(:lesson).index_by(&:id)
    stats.filter_map { |id, direction, answers, misses, learners| items[id] && Row.new(item: items[id], direction:, answers:, misses:, learners:) }
         .sort_by { |row| [ -row.misses.fdiv(row.answers), -row.misses, row.item.irish.to_s.downcase, row.item.id, row.direction ] }
         .then { |all| @limit ? all.first(@limit) : all }
  end

  # Answers whose word has since been deleted lose their card and are left out
  # by the join.
  def logs
    ReviewLog.joins(:quiz_question).merge(QuizQuestion.noun_form_cards)
             .where(user_id: User.where(approved: true, admin: false).select(:id), answered_at: @since..)
  end
end
