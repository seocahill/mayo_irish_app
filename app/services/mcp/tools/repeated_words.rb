module Mcp
  module Tools
    # Read-only: the Words taught more than once report (RepeatedWords), with
    # every place each word appears and where the word lists disagree.
    class RepeatedWords < Base
      LIMIT = 100

      tool_name "repeated_words"
      description "The Irish words that appear in more than one place in the word lists (two lessons, or more than once " \
                  "in one lesson), the same list as the Words taught more than once page. Matched on spelling only: a " \
                  "capital first letter, extra spaces and how a fada is encoded are ignored, nothing else, so a dialect " \
                  "form and another spelling are different words, as are nAthair and nathair. Returns count (words " \
                  "found), same_meaning_count (how many repeat a meaning), more (true when more than #{LIMIT} were found) " \
                  "and words. Words that repeat a meaning come first (same_meaning: true, the likely duplicates); a word " \
                  "with different meanings in different lessons is usually fine. Each word has irish (the first lesson's " \
                  "spelling, as a heading) and places: every place it appears in course order, with the word id, its " \
                  "Irish exactly as stored, the lesson number and title, whether the lesson is published, English, part " \
                  "of speech, and for nouns the gender (m or f), plural and genitive that word list gives (null when " \
                  "empty); same_lesson (more than once in one lesson); and disagreements: the noun details " \
                  "(gender, plural, genitive) two entries marked as nouns give differently (an empty field is a gap, not a " \
                  "disagreement). Up to #{LIMIT} words. Drafts are included. A repeat can be deliberate: this is a prompt " \
                  "for the designer, who decides. Changes nothing."
      annotations(
        title: "Repeated words",
        read_only_hint: true,
        destructive_hint: false,
        idempotent_hint: true,
        open_world_hint: false
      )
      input_schema(properties: {
                     lesson: { type: "integer", description: "Only words that appear in this lesson number" },
                     same_meaning_only: { type: "boolean", description: "Only words that repeat a meaning (default false)" }
                   })

      def self.call(server_context:, lesson: nil, same_meaning_only: false)
        groups = ::RepeatedWords.new.groups
        unless lesson.nil?
          found = Lesson.find_by(number: lesson)
          return error("There is no lesson #{lesson}.") unless found

          groups = groups.select { |group| group.items.any? { |item| item.lesson_id == found.id } }
        end
        groups = groups.select(&:same_meaning?) if same_meaning_only

        json_response(count: groups.size, same_meaning_count: groups.count(&:same_meaning?), more: groups.size > LIMIT,
                      words: groups.first(LIMIT).map { |group| group_entry(group) })
      end

      def self.group_entry(group)
        { irish: group.irish, same_meaning: group.same_meaning?, same_lesson: group.same_lesson?,
          disagreements: group.disagreements.map(&:to_s), places: group.items.map { |item| place(item) } }
      end

      def self.place(item)
        found = { id: item.id, irish: item.irish, lesson: { number: item.lesson.number, title: item.lesson.title, published: item.lesson.published? },
                  english: item.english, part_of_speech: item.part_of_speech }
        return found unless item.part_of_speech == "noun"

        found.merge(gender: item.gender.presence, plural: item.plural.presence, genitive: item.genitive.presence)
      end

      private_class_method :group_entry, :place
    end
  end
end
