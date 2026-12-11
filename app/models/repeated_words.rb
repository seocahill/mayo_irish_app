# Read-only report for course designers: the Irish words that appear more than
# once in the word lists (in two lessons, or twice in one), so an editor can
# spot real duplicates and word lists that disagree about the same noun.
#
# Words are matched on their spelling only, ignoring case, spacing and how a
# fada is encoded. Nothing is normalised beyond that: a dialect form and its
# standard spelling are different words here, as they are in the course.
#
# Groups where a meaning repeats come first, since those are the likely
# duplicates; a spelling with different meanings in different lessons (ná,
# "nor" and the imperative particle) is usually fine and comes after.
class RepeatedWords
  NOUN_FIELDS = %i[gender plural genitive].freeze

  Group = Data.define(:irish, :items) do
    def lesson_count = items.map(&:lesson_id).uniq.size
    def same_lesson? = lesson_count < items.size

    # True when two occurrences give the same meaning (ignoring case and spacing).
    def same_meaning?
      meanings = items.map { |item| RepeatedWords.key(item.english) }
      meanings.uniq.size < meanings.size
    end

    # The noun details the word lists disagree on, among the occurrences marked
    # as nouns. Blank values don't count as a disagreement: they're gaps.
    def disagreements
      nouns = items.select { |item| item.part_of_speech == "noun" }
      NOUN_FIELDS.select { |field| nouns.map { |item| item.public_send(field).to_s.strip }.reject(&:empty?).uniq.size > 1 }
    end
  end

  def self.key(text) = text.to_s.unicode_normalize(:nfc).downcase.squish

  def groups
    @groups ||= build_groups
  end

  def totals
    { words: groups.size, same_meaning: groups.count(&:same_meaning?) }
  end

  private

  def build_groups
    VocabularyItem.includes(:lesson).to_a
                  .group_by { |item| self.class.key(item.irish) }
                  .reject { |key, items| key.empty? || items.size < 2 }
                  .map { |_key, items| Group.new(irish: items.first.irish, items: sort_items(items)) }
                  .sort_by { |group| [ group.same_meaning? ? 0 : 1, -group.items.size, self.class.key(group.irish) ] }
  end

  def sort_items(items)
    items.sort_by { |item| [ item.lesson.position, item.lesson.number, item.position, item.id ] }
  end
end
