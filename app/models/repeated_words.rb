# Read-only report for course designers: the Irish words that appear more than
# once in the word lists (in two lessons, or twice in one), so an editor can
# spot real duplicates and word lists that disagree about the same noun.
#
# Words are matched on their spelling only, ignoring a capital first letter,
# extra spaces and how a fada is encoded. Nothing is normalised beyond that: a
# dialect form and its standard spelling are different words here, as they are
# in the course, and so are nAthair (eclipsed athair) and nathair, since a
# capital after the first letter is kept.
#
# Groups where a meaning repeats come first, since those are the likely
# duplicates; a spelling with different meanings in different lessons (ná,
# "nor" and the imperative particle) is usually fine and comes after.
class RepeatedWords
  NOUN_FIELDS = %i[gender plural genitive].freeze

  Group = Data.define(:irish, :items) do
    def lesson_count = items.map(&:lesson_id).uniq.size
    def same_lesson? = lesson_count < items.size

    # True when two occurrences give the same English (ignoring case and spacing).
    def same_meaning?
      meanings = items.map { |item| item.english.to_s.downcase.squish }
      meanings.uniq.size < meanings.size
    end

    # The noun details the word lists disagree on, among the occurrences marked
    # as nouns. Blank values don't count as a disagreement: they're gaps.
    def disagreements
      nouns = items.select { |item| item.part_of_speech == "noun" }
      NOUN_FIELDS.select { |field| nouns.map { |item| item.public_send(field).to_s.strip }.reject(&:empty?).uniq.size > 1 }
    end
  end

  def self.key(text)
    squished = text.to_s.unicode_normalize(:nfc).squish
    squished[0].to_s.downcase + squished[1..].to_s
  end

  # For a lesson's word list: each word's other places in the given lessons,
  # as { item id => [lessons] }, in course order, one entry per lesson. Words
  # are matched as on the page (only stored spaces at either end are ignored
  # in the lookup, not doubled spaces inside).
  def self.elsewhere(items, lessons:)
    keys = items.to_h { |item| [ item.id, key(item.irish) ] }
    spellings = keys.values.reject(&:empty?).flat_map { |key| [ key, key[0].upcase + key[1..] ] }.uniq
    return {} if spellings.empty?

    others = VocabularyItem.where(lesson: lessons).where.not(lesson_id: items.map(&:lesson_id))
                           .where("TRIM(vocabulary_items.irish) IN (?)", spellings).includes(:lesson)
                           .group_by { |other| key(other.irish) }
    keys.filter_map do |id, key|
      found = others.fetch(key, []).map(&:lesson).uniq.sort_by { |lesson| [ lesson.position, lesson.number ] }
      [ id, found ] if found.any?
    end.to_h
  end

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
                  .map { |_key, items| group_of(sort_items(items)) }
                  .sort_by { |group| [ group.same_meaning? ? 0 : 1, -group.items.size, self.class.key(group.irish) ] }
  end

  # Headed by the spelling in the first lesson, in course order.
  def group_of(items) = Group.new(irish: items.first.irish.squish, items: items)

  def sort_items(items)
    items.sort_by { |item| [ item.lesson.position, item.lesson.number, item.position, item.id ] }
  end
end
