# Read-only report for course designers: the phrases (whole sentences, mostly a
# grammar rule's examples) learners answer wrongly most often in review,
# hardest first, each with the grammar rule it comes from when it has one.
# Counted like HardWords: approved learners only (not admins), over the last
# DAYS days, both directions of a phrase together.
class HardPhrases
  DAYS = HardWords::DAYS
  MIN_ANSWERS = HardWords::MIN_ANSWERS
  LIMIT = HardWords::LIMIT

  Row = Data.define(:phrase, :answers, :misses, :learners) do
    def miss_percent = (misses * 100.0 / answers).round

    # The rule the phrase illustrates: its own source, or the rule of the
    # grammar section it was taken from. Nil for a phrase from elsewhere.
    def grammar_rule
      case phrase.source
      when GrammarRule then phrase.source
      when GrammarSection then phrase.source.grammar_rule
      end
    end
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
    phrases = Phrase.where(id: stats.map(&:first)).includes(:lesson, :source).index_by(&:id)
    rows = stats.filter_map { |id, answers, misses, learners| phrases[id] && Row.new(phrase: phrases[id], answers:, misses:, learners:) }
                .sort_by { |row| [ -row.misses.fdiv(row.answers), -row.misses, row.phrase.irish.downcase ] }
                .then { |all| @limit ? all.first(@limit) : all }
    preload(rows.map(&:phrase).map(&:source).grep(GrammarSection), :grammar_rule)
    preload(rows.filter_map(&:grammar_rule), :lesson)
    rows
  end

  def preload(records, association)
    ActiveRecord::Associations::Preloader.new(records: records, associations: association).call
  end

  # Answers whose question has since been pruned (its phrase deleted) lose
  # their question and are left out by the join.
  def logs
    ReviewLog.joins(:quiz_question)
             .where(user_id: User.where(approved: true, admin: false).select(:id), answered_at: @since..,
                    quiz_questions: { source_type: "Phrase", direction: QuizQuestion::DIRECTIONS })
  end
end
