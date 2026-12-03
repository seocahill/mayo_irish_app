# A designer-entered pair: a Connemara (or standard) form found in the course
# skeleton and the Mayo form that should replace it, with where each comes
# from. The app never writes these; it only finds where the other form turns
# up so a designer can decide.
class DialectSubstitution < ApplicationRecord
  normalizes :other_form, :mayo_form, with: ->(v) { v.strip }
  validates :other_form, :mayo_form, presence: true
  validates :other_form, uniqueness: { case_sensitive: false }

  scope :ordered, -> { order(Arel.sql("LOWER(other_form)")) }

  Hit = Struct.new(:substitution, :place, :text, :path, keyword_init: true)

  # Where the other forms appear in a lesson: its vocabulary, vocabulary notes,
  # grammar rules, text blocks, exercises, phrases (which include each sentence
  # of the reading texts) and intro transcript. Proposals only; nothing is changed.
  def self.hits_in(lesson, substitutions = ordered.to_a)
    return [] if substitutions.empty?

    found = []
    each_text(lesson) do |place, text, path|
      substitutions.each do |s|
        found << Hit.new(substitution: s, place: place, text: text, path: path) if IrishText.includes?(text, s.other_form)
      end
    end
    found
  end

  # Across the whole course: for each pair, the lessons where the other form
  # still turns up. Read-only; returns { substitution => [lesson, ...] }.
  def self.lessons_by_pair
    substitutions = ordered.to_a
    result = substitutions.index_with { [] }
    return result if result.empty?

    Lesson.ordered.includes(:vocabulary_items, :exercises, :phrases, :rich_text_vocabulary_notes_content).each do |lesson|
      hits_in(lesson, substitutions).map(&:substitution).uniq.each { |s| result[s] << lesson }
    end
    result
  end

  def self.each_text(lesson)
    routes = Rails.application.routes.url_helpers
    on_editor = ->(anchor) { routes.edit_lesson_path(lesson, anchor: anchor) }
    # An unsaved row (a failed save re-rendering the editor) has no id on the page.
    on_row = ->(record) { on_editor.call(ActionView::RecordIdentifier.dom_id(record)) if record.persisted? }
    lesson.vocabulary_items.each do |v|
      yield "#{I18n.t('dialect_substitutions.places.vocabulary')}: #{v.irish}", [ v.irish, v.plural, v.genitive, v.notes ].compact.join(" "),
            on_row.call(v)
    end
    notes = lesson.vocabulary_notes_content&.to_plain_text
    if notes.present?
      yield I18n.t("dialect_substitutions.places.vocabulary_notes"), notes, on_editor.call("vocabulary-notes")
    end
    lesson.grammar_rules.with_rich_text_body.includes(grammar_sections: :rich_text_body).each do |rule|
      yield "#{I18n.t('dialect_substitutions.places.grammar')}: #{rule.title}", [ rule.body.to_plain_text, *rule.grammar_sections.map { |s| s.body.to_plain_text } ].join(" "), routes.edit_grammar_rule_path(rule)
    end
    lesson.lesson_blocks.where(block_type: "text").with_rich_text_body.each do |block|
      yield "#{I18n.t('dialect_substitutions.places.text')}: #{block.caption.presence || block.id}", block.body.to_plain_text, routes.edit_lesson_block_path(block)
    end
    lesson.exercises.each do |e|
      yield "#{I18n.t('dialect_substitutions.places.exercise')}: #{e.number}", [ e.prompt, e.answer ].compact.join(" "),
            on_row.call(e)
    end
    lesson.phrases.each do |ph|
      yield "#{I18n.t('dialect_substitutions.places.phrase')}: #{ph.irish.to_s.truncate(40)}", [ ph.irish, ph.notes ].compact.join(" "), nil
    end
    yield I18n.t("dialect_substitutions.places.intro"), lesson.intro_video_transcript.to_s, on_editor.call("lesson_intro_video_transcript")
  end

  # Prompt lines for the AI conversation: use the Mayo form, not the other.
  def self.prompt_note
    pairs = ordered.map { |s| "#{s.other_form} → #{s.mayo_form}" }
    return if pairs.empty?

    "MAYO FORMS: where you would use a form on the left, use the Mayo form on the right instead:\n#{pairs.join("\n")}"
  end
end
