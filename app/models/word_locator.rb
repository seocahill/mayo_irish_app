# Where a word is taught, heard and practised in the course: the vocabulary
# items that match it, with their recordings, listening clips and review
# questions and how learners are reviewing them, the lessons that use it in a
# phrase, an exercise or their own text, the grammar rules that mention it,
# and the Mayo speakers' listening clips that say it.
# Read-only; shared by the "Where is it taught" page and the where_is_taught
# MCP tool.
class WordLocator
  LIMIT = 10
  MIN_LENGTH = 2

  # reviewing: how many learners (approved, not admins) have the word's
  # meaning cards in their daily review; known_by: how many know it (every
  # meaning card known, the bar Today uses); answers and misses: all their
  # answers on those cards ever, and how many were wrong (the all-time
  # counters, unlike the 90-day "Words learners miss" report).
  Match = Data.define(:item, :has_recording, :listening_clips, :quiz_questions,
                      :reviewing, :known_by, :answers, :misses)

  attr_reader :term

  def initialize(term)
    @term = term.to_s.strip
  end

  def valid?
    term.length >= MIN_LENGTH
  end

  def matches
    return [] unless valid?

    @matches ||= begin
      items = VocabularyItem.includes(:lesson, :audio_attachment)
                            .where("irish LIKE :q ESCAPE '\\' OR english LIKE :q ESCAPE '\\'", q: like)
                            .order(:lesson_id, :position).limit(LIMIT + 1).to_a
      @more_matches = items.size > LIMIT
      items = items.first(LIMIT)
      ids = items.map(&:id)
      clips = ListeningClip.where(vocabulary_item_id: ids).group(:vocabulary_item_id).count
      quizzes = QuizQuestion.meaning_cards.where(source_id: ids).group(:source_id).count
      reviews = review_stats(ids, quizzes)
      items.map do |item|
        stats = reviews.fetch(item.id, { reviewing: 0, known_by: 0, answers: 0, misses: 0 })
        Match.new(item: item, has_recording: item.audio.attached? || item.audio_url.present?,
                  listening_clips: clips[item.id].to_i, quiz_questions: quizzes[item.id].to_i, **stats)
      end
    end
  end

  def phrase_lessons
    all_phrase_lessons.first(LIMIT)
  end

  def exercise_lessons
    all_exercise_lessons.first(LIMIT)
  end

  # Whether more than LIMIT words or lessons matched, so a page can say it
  # shows only the first ones.
  def more_matches?
    matches
    @more_matches.present?
  end

  # Grammar rules whose title, text, or a section's label or text mentions the
  # term, earliest lesson first.
  def grammar_rules
    all_grammar_rules.first(LIMIT)
  end

  # Listening clips whose phrase (Irish or its English) contains the term,
  # whichever course word they were found for, shortest first. Hidden ones are
  # included, for the page to mark.
  def clips
    all_clips.first(LIMIT)
  end

  # Lessons whose own text uses the term: the reading texts, content blocks,
  # introduction (the video transcript) and vocabulary notes.
  def text_lessons
    all_text_lessons.first(LIMIT)
  end

  def more_phrase_lessons? = all_phrase_lessons.size > LIMIT
  def more_exercise_lessons? = all_exercise_lessons.size > LIMIT
  def more_text_lessons? = all_text_lessons.size > LIMIT
  def more_grammar_rules? = all_grammar_rules.size > LIMIT
  def more_clips? = all_clips.size > LIMIT

  private

  # Learners' reviews of these words' meaning cards, in one grouped query
  # (a row per word and learner), summed per word. Counts only.
  def review_stats(ids, cards_per_word)
    known_sql = ApplicationRecord.sanitize_sql_array(
      [ "SUM(CASE WHEN quiz_reviews.fsrs_state = ? AND quiz_reviews.stability >= ? THEN 1 ELSE 0 END)",
        QuizReview::REVIEW_STATE, QuizReview::KNOWN_STABILITY ]
    )
    rows = QuizReview.joins(:quiz_question).merge(QuizQuestion.meaning_cards)
                     .where(quiz_questions: { source_id: ids })
                     .where(user_id: User.where(approved: true, admin: false).select(:id))
                     .group("quiz_questions.source_id", "quiz_reviews.user_id")
                     .pluck(Arel.sql("quiz_questions.source_id"), Arel.sql(known_sql),
                            Arel.sql("SUM(quiz_reviews.times_correct)"), Arel.sql("SUM(quiz_reviews.times_wrong)"))

    rows.each_with_object({}) do |(item_id, known, right, wrong), acc|
      stats = acc[item_id] ||= { reviewing: 0, known_by: 0, answers: 0, misses: 0 }
      stats[:reviewing] += 1
      stats[:known_by] += 1 if known.to_i >= cards_per_word[item_id].to_i
      stats[:answers] += right.to_i + wrong.to_i
      stats[:misses] += wrong.to_i
    end
  end

  def all_phrase_lessons
    return [] unless valid?

    @all_phrase_lessons ||= lessons_for(Phrase.where("irish LIKE :q ESCAPE '\\' OR english LIKE :q ESCAPE '\\'", q: like).distinct.pluck(:lesson_id))
  end

  def all_exercise_lessons
    return [] unless valid?

    @all_exercise_lessons ||= lessons_for(Exercise.where("prompt LIKE :q ESCAPE '\\' OR answer LIKE :q ESCAPE '\\'", q: like).distinct.pluck(:lesson_id))
  end

  # Reading texts and content blocks are matched on the search index's plain
  # text, like the grammar below. A lesson's own index entry isn't used: it
  # also holds the book's raw OCR columns and an import note, which learners
  # never see. Its introduction and vocabulary notes are matched directly.
  def all_text_lessons
    return [] unless valid?

    @all_text_lessons ||= begin
      hits = index_hits(%w[TextPassage LessonBlock])
      lessons_for(lesson_ids_of(TextPassage, hits["TextPassage"]) + lesson_ids_of(LessonBlock, hits["LessonBlock"]) +
                  Lesson.where("intro_video_transcript LIKE ? ESCAPE '\\'", like).pluck(:id) + notes_lesson_ids)
    end
  end

  def lesson_ids_of(model, ids)
    ids.present? ? model.where(id: ids).pluck(:lesson_id) : []
  end

  # Vocabulary notes are rich text: narrowed in SQL, then checked against the
  # plain text so markup can't match.
  def notes_lesson_ids
    ActionText::RichText.where(record_type: "Lesson", name: "vocabulary_notes_content")
                        .where("body LIKE ? ESCAPE '\\'", like)
                        .select { |text| text.to_plain_text.downcase.include?(term.downcase) }.map(&:record_id)
  end

  def all_clips
    return [] unless valid?

    @all_clips ||= ListeningClip.includes(vocabulary_item: :lesson)
                                .where("listening_clips.irish LIKE :q ESCAPE '\\' OR listening_clips.english LIKE :q ESCAPE '\\'", q: like)
                                .shortest_first.limit(LIMIT + 1).to_a
  end

  # Matched in the search index, which holds each rule's and section's text as
  # plain text (so markup in the rich text can't match or split a word). Only
  # the body is matched: it starts with the rule's title or the section's label,
  # and a section's index title can still carry its rule's old title.
  def all_grammar_rules
    return [] unless valid?

    @all_grammar_rules ||= begin
      hits = index_hits(%w[GrammarRule GrammarSection])
      rule_ids = hits.fetch("GrammarRule", []) +
                 GrammarSection.where(id: hits.fetch("GrammarSection", [])).pluck(:grammar_rule_id)
      GrammarRule.joins(:lesson).includes(:lesson).where(id: rule_ids.uniq)
                 .order("lessons.number", :position, :id).limit(LIMIT + 1).to_a
    end
  end

  # The ids of the records of these types whose indexed text contains the
  # term, by type.
  def index_hits(types)
    return {} unless SearchIndex.table_exists?

    sql = ApplicationRecord.sanitize_sql_array([ <<~SQL, types, like ])
      SELECT record_type, record_id FROM search_documents
      WHERE record_type IN (?) AND body LIKE ? ESCAPE '\\'
    SQL
    ApplicationRecord.connection.select_rows(sql).group_by(&:first).transform_values { |rows| rows.map { |row| row.last.to_i } }
  end

  def like
    "%#{VocabularyItem.sanitize_sql_like(term)}%"
  end

  def lessons_for(ids)
    Lesson.where(id: ids.uniq).order(:number).limit(LIMIT + 1).to_a
  end
end
