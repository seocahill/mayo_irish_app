module Mcp
  module Tools
    # Read-only: the Words learners miss and Phrases learners miss reports
    # (HardWords, HardPhrases), as counts only; no learner is named.
    class WhatLearnersMiss < Base
      LIMIT = HardWords::LIMIT
      KINDS = %w[words phrases].freeze

      tool_name "what_learners_miss"
      description "The course words and phrases learners answer wrongly most often in their daily review, hardest first: " \
                  "the same lists as the Words learners miss and Phrases learners miss pages. Counts approved learners " \
                  "only (not admins), over the last #{HardWords::DAYS} days, both directions (Irish to English and back) " \
                  "together, and only items answered at least #{HardWords::MIN_ANSWERS} times. Returns days, min_answers, " \
                  "and words and phrases (each up to #{LIMIT}, with words_more / phrases_more true when more were found). " \
                  "Each item has its id, irish and english exactly as stored, its lesson (number, title, published), " \
                  "answers, misses, miss_percent and learners (how many learners missed it at least once). A phrase also " \
                  "has grammar_rule (id, title and lesson number of the rule it illustrates, directly or through one of " \
                  "the rule's sections; null for a phrase from elsewhere). Words count meanings only; a noun's gender, " \
                  "plural and genitive cards are not included. Drafts are included. No learner is named. A hard item may need a recording, a " \
                  "clearer meaning or explanation, or another place in the course: that is the designer's call. Changes " \
                  "nothing."
      annotations(
        title: "What learners miss",
        read_only_hint: true,
        destructive_hint: false,
        idempotent_hint: true,
        open_world_hint: false
      )
      input_schema(properties: {
                     lesson: { type: "integer", description: "Only items from this lesson number" },
                     kind: { type: "string", enum: KINDS, description: "Only words or only phrases (default both)" }
                   })

      def self.call(server_context:, lesson: nil, kind: nil)
        return error("kind must be words or phrases.") unless kind.nil? || KINDS.include?(kind)

        unless lesson.nil?
          found = Lesson.find_by(number: lesson)
          return error("There is no lesson #{lesson}.") unless found
        end

        result = { days: HardWords::DAYS, min_answers: HardWords::MIN_ANSWERS }
        if kind.nil? || kind == "words"
          rows = in_lesson(HardWords.new(limit: nil).rows, found) { |row| row.item.lesson_id }
          result.merge!(words: rows.first(LIMIT).map { |row| entry(row, row.item) }, words_more: rows.size > LIMIT)
        end
        if kind.nil? || kind == "phrases"
          rows = in_lesson(HardPhrases.new(limit: nil).rows, found) { |row| row.phrase.lesson_id }
          result.merge!(phrases: rows.first(LIMIT).map { |row| entry(row, row.phrase).merge(grammar_rule: rule(row.grammar_rule)) },
                        phrases_more: rows.size > LIMIT)
        end
        json_response(result)
      end

      def self.in_lesson(rows, lesson)
        lesson ? rows.select { |row| yield(row) == lesson.id } : rows
      end

      def self.entry(row, record)
        { id: record.id, irish: record.irish, english: record.english,
          lesson: { number: record.lesson.number, title: record.lesson.title, published: record.lesson.published? },
          answers: row.answers, misses: row.misses, miss_percent: row.miss_percent, learners: row.learners }
      end

      def self.rule(rule)
        rule && { id: rule.id, title: rule.title, lesson: rule.lesson.number }
      end

      private_class_method :in_lesson, :entry, :rule
    end
  end
end
