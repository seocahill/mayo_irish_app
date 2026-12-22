class VocabularyItem < ApplicationRecord
  include Searchable
  include EditHistory

  tracked_in_lesson_history lesson_id: ->(v) { v.lesson_id },
                            label: ->(v) { v.irish }

  belongs_to :lesson
  has_one_attached :audio
  has_many :quiz_questions, as: :source, dependent: :destroy
  has_many :recording_suggestions, dependent: :destroy
  has_many :listening_clips, dependent: :destroy
  has_many :form_suggestion_dismissals, dependent: :destroy

  validates :irish, presence: true
  validates :english, presence: true

  searchable title: ->(v) { "#{v.irish} — #{v.english}" },
             body: ->(v) { [v.irish, v.english, v.phonetic, v.plural, v.genitive, v.notes] },
             lesson_number: ->(v) { v.lesson&.number }

  PARTS_OF_SPEECH = %w[noun verb adjective adverb other].freeze
  normalizes :part_of_speech, with: ->(v) { v.presence }
  validates :part_of_speech, inclusion: { in: PARTS_OF_SPEECH }, allow_nil: true
  normalizes :source, with: ->(v) { v.to_s.strip.presence }
  validates :source, length: { maximum: 200 }

  GENDERS = { 'm' => 'Masc.', 'f' => 'Fem.' }.freeze

  # An editor changing an accepted form by hand means it no longer comes from that entry.
  before_save do
    self.plural_source_entry_id = nil if plural_changed? && !plural_source_entry_id_changed?
    self.genitive_source_entry_id = nil if genitive_changed? && !genitive_source_entry_id_changed?
  end

  # Keep the plural, genitive and gender review cards in step with an editor's
  # change: a changed form or gender updates its card, a removed form removes
  # it. A gender card stays when the word stops being a noun, with learners'
  # history on it, but drops out of reviews (QuizQuestion.still_answerable).
  after_update_commit :refresh_noun_form_cards,
                      if: -> { saved_change_to_plural? || saved_change_to_genitive? || saved_change_to_gender? || saved_change_to_part_of_speech? || saved_change_to_irish? }

  # English that is only an editor's note in brackets, like "(see this lesson)"
  # or "(man's name)", has nothing a learner could recall, so no meaning card
  # asks it and it isn't counted among the words to know. "there (see this
  # lesson)" is a real gloss. The word, its English and any cards stay as they
  # are; only what is asked and counted changes (QuizQuestion.still_answerable).
  # Only the whitespace SQLite's TRIM below strips, so the two always agree.
  NOTE_ONLY_ENGLISH = /\A[ \t\n\r]*\([^()]*\)[ \t\n\r]*\z/
  TRIMMED_ENGLISH = "TRIM(vocabulary_items.english, ' ' || char(9) || char(10) || char(13))".freeze
  NOTE_ONLY_ENGLISH_SQL = <<~SQL.squish.freeze
    #{TRIMMED_ENGLISH} LIKE '(%)'
    AND instr(substr(#{TRIMMED_ENGLISH}, 2, length(#{TRIMMED_ENGLISH}) - 2), '(') = 0
    AND instr(substr(#{TRIMMED_ENGLISH}, 2, length(#{TRIMMED_ENGLISH}) - 2), ')') = 0
  SQL
  scope :note_only_english, -> { where(NOTE_ONLY_ENGLISH_SQL) }
  # The words a learner can come to know: what "words known" counts out of.
  scope :recallable, -> { where.not(id: note_only_english.select(:id)) }

  scope :unclassified, -> { where(part_of_speech: nil) }
  scope :ordered, -> { order(:position) }
  # Said by a speaker: an uploaded recording or an approved one from Abairt.
  # The SQL side of Lesson#words_open_to_abairt_recordings: no uploaded
  # recording, and no linked one unless it came from Abairt (it has a credit).
  scope :open_to_abairt_recordings, -> {
    left_joins(:audio_attachment).where(active_storage_attachments: { id: nil })
      .where("COALESCE(vocabulary_items.audio_url, '') = '' OR COALESCE(vocabulary_items.audio_credit, '') <> ''")
  }
  scope :with_recording, -> { left_joins(:audio_attachment).where("vocabulary_items.audio_url <> '' OR active_storage_attachments.id IS NOT NULL") }

  def refresh_noun_form_cards
    QuizQuestion.sync_noun_forms([ self ])
    blank = QuizQuestion::FORM_DIRECTIONS.select { |direction| public_send(direction).blank? }
    quiz_questions.where(direction: blank).destroy_all if blank.any?
  end

  # Only a word an editor has marked as a noun is asked for its gender: every
  # word has one by default (masculine), so the gender alone says nothing.
  def gender_card? = part_of_speech == "noun" && GENDERS.key?(gender)

  def note_only_english? = english.to_s.match?(NOTE_ONLY_ENGLISH)

  def gender_label
    GENDERS[gender] || ''
  end
end
