# Read-only report for course designers: the nouns whose gender card (masculine
# or feminine, see QuizQuestion.sync_genders) learners answer wrongly most often
# in the daily review, hardest first. Every word starts out masculine, so a noun
# near the top may have the wrong gender in its word list; the editor decides.
# Same rules as HardWords: approved learners only (not admins), the last DAYS
# days, at least MIN_ANSWERS answers.
class HardGenders
  DAYS = HardWords::DAYS
  MIN_ANSWERS = HardWords::MIN_ANSWERS
  LIMIT = HardWords::LIMIT

  Row = Data.define(:item, :answers, :misses, :learners) do
    def miss_percent = (misses * 100.0 / answers).round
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
    stats = logs.group("quiz_questions.source_id")
                .having("COUNT(*) >= ? AND SUM(CASE WHEN review_logs.correct THEN 0 ELSE 1 END) > 0", MIN_ANSWERS)
                .pluck(Arel.sql("quiz_questions.source_id"), Arel.sql("COUNT(*)"),
                       Arel.sql("SUM(CASE WHEN review_logs.correct THEN 0 ELSE 1 END)"),
                       Arel.sql("COUNT(DISTINCT CASE WHEN review_logs.correct THEN NULL ELSE review_logs.user_id END)"))
    items = VocabularyItem.where(id: stats.map(&:first)).includes(:lesson).index_by(&:id)
    stats.filter_map { |id, answers, misses, learners| items[id] && Row.new(item: items[id], answers:, misses:, learners:) }
         .sort_by { |row| [ -row.misses.fdiv(row.answers), -row.misses, row.item.irish.to_s.downcase, row.item.id ] }
         .then { |all| @limit ? all.first(@limit) : all }
  end

  # Answers whose word has since been deleted lose their card and are left out
  # by the join.
  def logs
    ReviewLog.joins(:quiz_question).merge(QuizQuestion.gender_cards)
             .where(user_id: User.where(approved: true, admin: false).select(:id), answered_at: @since..)
  end
end
