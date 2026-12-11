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
  # as { item id => [lessons] }, one entry per lesson, in course order
  # (Lesson.ordered). Matched exactly as on the page: the other lessons' words
  # are read as plain spellings and keyed in Ruby, since SQL can't normalise a
  # fada or inner spaces the same way. Lessons are loaded without their long
  # text columns.
  def self.elsewhere(items, lessons:)
    keys = items.to_h { |item| [ item.id, key(item.irish) ] }.reject { |_id, key| key.empty? }
    return {} if keys.empty?

    wanted = keys.values.to_set
    lesson_ids = VocabularyItem.where(lesson: lessons).where.not(lesson_id: items.map(&:lesson_id).uniq)
                               .pluck(:lesson_id, :irish)
                               .each_with_object(Hash.new { |hash, k| hash[k] = Set.new }) do |(lesson_id, irish), found|
                                 key = key(irish)
                                 found[key] << lesson_id if wanted.include?(key)
                               end
    return {} if lesson_ids.empty?

    found = Lesson.where(id: lesson_ids.values.reduce(:|).to_a).ordered
                  .select(:id, :number, :title, :position, :published).to_a
    keys.filter_map do |id, key|
      places = found.select { |lesson| lesson_ids[key].include?(lesson.id) } if lesson_ids.key?(key)
      [ id, places ] if places.present?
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
