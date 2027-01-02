class Phrase < ApplicationRecord
  include Searchable
  include EditHistory

  # In the lesson's history, so a phrase added in the editor can be undone.
  tracked_in_lesson_history lesson_id: ->(p) { p.lesson_id }, label: ->(p) { p.irish }

  belongs_to :lesson
  belongs_to :source, polymorphic: true, optional: true
  has_many :quiz_questions, as: :source, dependent: :destroy

  validates :irish, presence: true

  # Phrases that become review cards (QuizQuestion.sync_phrases): Irish and
  # English both given, and short enough to make a fair multiple-choice card.
  # The scope and reviewable? say the same thing, in SQL and in Ruby.
  scope :reviewable, lambda {
    max = QuizQuestion::MAX_PHRASE_LENGTH
    where.not(english: nil).where("TRIM(phrases.irish) <> '' AND TRIM(phrases.english) <> ''")
         .where("length(phrases.irish) <= ? AND length(phrases.english) <= ?", max, max)
  }

  def reviewable?
    irish.present? && english.present? &&
      irish.length <= QuizQuestion::MAX_PHRASE_LENGTH && english.length <= QuizQuestion::MAX_PHRASE_LENGTH
  end

  searchable title: ->(p) { p.irish },
             body: ->(p) { [p.irish, p.english] },
             lesson_number: ->(p) { p.lesson&.number }
end
