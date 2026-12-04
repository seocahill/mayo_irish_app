# Where a word is taught, heard and practised in the course: the vocabulary
# items that match it, with their recordings, listening clips and review
# questions, the lessons that use it in a phrase or exercise, the grammar
# rules that mention it, and the Mayo speakers' listening clips that say it.
# Read-only; shared by the "Where is it taught" page and the where_is_taught
# MCP tool.
class WordLocator
  LIMIT = 10
  MIN_LENGTH = 2

  Match = Data.define(:item, :has_recording, :listening_clips, :quiz_questions)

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
      items.map do |item|
        Match.new(item: item, has_recording: item.audio.attached? || item.audio_url.present?,
                  listening_clips: clips[item.id].to_i, quiz_questions: quizzes[item.id].to_i)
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

  def more_phrase_lessons? = all_phrase_lessons.size > LIMIT
  def more_exercise_lessons? = all_exercise_lessons.size > LIMIT
  def more_grammar_rules? = all_grammar_rules.size > LIMIT
  def more_clips? = all_clips.size > LIMIT

  private

  def all_phrase_lessons
    return [] unless valid?

    @all_phrase_lessons ||= lessons_for(Phrase.where("irish LIKE :q ESCAPE '\\' OR english LIKE :q ESCAPE '\\'", q: like).distinct.pluck(:lesson_id))
  end

  def all_exercise_lessons
    return [] unless valid?

    @all_exercise_lessons ||= lessons_for(Exercise.where("prompt LIKE :q ESCAPE '\\' OR answer LIKE :q ESCAPE '\\'", q: like).distinct.pluck(:lesson_id))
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
      hits = grammar_index_hits
      rule_ids = hits.fetch("GrammarRule", []) +
                 GrammarSection.where(id: hits.fetch("GrammarSection", [])).pluck(:grammar_rule_id)
      GrammarRule.joins(:lesson).includes(:lesson).where(id: rule_ids.uniq)
                 .order("lessons.number", :position, :id).limit(LIMIT + 1).to_a
    end
  end

  def grammar_index_hits
    return {} unless SearchIndex.table_exists?

    sql = ApplicationRecord.sanitize_sql_array([ <<~SQL, like ])
      SELECT record_type, record_id FROM search_documents
      WHERE record_type IN ('GrammarRule', 'GrammarSection') AND body LIKE ? ESCAPE '\\'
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
