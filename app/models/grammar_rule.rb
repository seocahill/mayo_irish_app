class GrammarRule < ApplicationRecord
  include Searchable
  include EditHistory

  tracked_in_lesson_history lesson_id: ->(r) { r.lesson_id },
                            label: ->(r) { r.title }

  belongs_to :lesson
  has_many :grammar_sections, -> { order(:position) }, dependent: :destroy
  has_many :phrases, as: :source, dependent: :destroy

  validates :number, presence: true
  validates :title, presence: true

  has_rich_text :body

  # Rules that never come back in the daily review: none of their example
  # phrases (the rule's own, or its sections') is one that becomes a review
  # card (Phrase.reviewable) or already has one. Cards are built when a
  # learner opens the lesson, so this asks whether a phrase qualifies, not
  # whether its card exists yet.
  scope :not_in_review, lambda {
    reviewed = Phrase.reviewable.or(Phrase.where(id: QuizQuestion.phrase_cards.select(:source_id)))
                     .where.not(source_id: nil)
    by_section = GrammarSection.where(id: reviewed.where(source_type: "GrammarSection").select(:source_id)).select(:grammar_rule_id)
    where.not(id: reviewed.where(source_type: "GrammarRule").select(:source_id)).where.not(id: by_section)
  }

  searchable title: ->(r) { r.title },
             body: ->(r) { [r.title, r.body&.to_plain_text] },
             lesson_number: ->(r) { r.lesson&.number }
end
