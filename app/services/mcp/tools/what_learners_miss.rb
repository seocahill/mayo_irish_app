module Mcp
  module Tools
    # Read-only: the Words, Phrases, Genders, Plurals and genitives, and
    # Exercises learners miss reports (HardWords, HardPhrases, HardGenders,
    # HardNounForms, HardExercises), as counts only; no learner is named.
    class WhatLearnersMiss < Base
      LIMIT = HardWords::LIMIT
      # Each kind: its report, how its row names the course record, and how an entry is built.
      REPORTS = {
        "words" => [ HardWords, :item, :words_entry ],
        "phrases" => [ HardPhrases, :phrase, :phrases_entry ],
        "genders" => [ HardGenders, :item, :genders_entry ],
        "noun_forms" => [ HardNounForms, :item, :noun_forms_entry ],
        "exercises" => [ HardExercises, :exercise, :exercises_entry ]
      }.freeze
      KINDS = REPORTS.keys.freeze

      tool_name "what_learners_miss"
      description "The course words, phrases, noun cards and exercises learners answer wrongly most often in their daily " \
                  "review, hardest first: the same lists as the Words learners miss, Phrases learners miss, Genders learners " \
                  "miss, Plurals and genitives learners miss and Exercises learners find hard pages. Counts approved " \
                  "learners only (not admins), over the last #{HardWords::DAYS} days, and only cards answered at least #{HardWords::MIN_ANSWERS} times. Returns days, " \
                  "min_answers, and words, phrases, genders, noun_forms and exercises (each up to #{LIMIT}, with words_more, " \
                  "phrases_more, genders_more, noun_forms_more and exercises_more true when more were found); kind picks " \
                  "just one list. Each item has its id, its lesson (number, title, published), answers, misses, " \
                  "miss_percent and learners (how many learners missed it at least once); words, phrases, genders and " \
                  "noun_forms also have irish and english exactly as stored. Words count " \
                  "meanings only, both directions (Irish to English and back) together. A phrase also has grammar_rule " \
                  "(id, title and lesson number of the rule it illustrates, directly or through one of the rule's " \
                  "sections; null for a phrase from elsewhere). A gender (the noun to masculine or feminine, two choices) " \
                  "also has marked_noun (whether the word list still marks it a noun) and gender (\"masculine\" or " \
                  "\"feminine\" as the word list gives it now, null when it isn't marked a noun or has no gender); every word starts out " \
                  "masculine, so a noun near the top may have the wrong gender in its word list. A noun_forms item is one " \
                  "card, the word to its plural or its genitive, so a word can appear twice: it also has form_kind " \
                  "(\"plural\" or \"genitive\") and form (the form the word list gives now); these cards are self-rated, so " \
                  "a miss is the learner's own Again. An exercise has number, prompt and answer (the answer an editor wrote, " \
                  "exactly as stored; null when blank or removed since, which also takes the card out of reviews), and " \
                  "is self-rated in the same way. Drafts are included. No learner is named. A hard item may need a " \
                  "recording, a clearer meaning, prompt or explanation, a check of its gender, form or answer against the " \
                  "sources, or " \
                  "another place in the course: that is the designer's call. Changes nothing."
      annotations(
        title: "What learners miss",
        read_only_hint: true,
        destructive_hint: false,
        idempotent_hint: true,
        open_world_hint: false
      )
      input_schema(properties: {
                     lesson: { type: "integer", description: "Only items from this lesson number" },
                     kind: { type: "string", enum: KINDS,
                             description: "Only words, phrases, genders, noun_forms (plurals and genitives) or exercises; default all five" }
                   })

      def self.call(server_context:, lesson: nil, kind: nil)
        return error("kind must be one of #{KINDS.join(', ')}.") unless kind.nil? || KINDS.include?(kind)

        unless lesson.nil?
          found = Lesson.find_by(number: lesson)
          return error("There is no lesson #{lesson}.") unless found
        end

        result = { days: HardWords::DAYS, min_answers: HardWords::MIN_ANSWERS }
        REPORTS.each do |list, (report, record, builder)|
          next unless kind.nil? || kind == list

          rows = report.new(limit: nil).rows
          rows = rows.select { |row| row.public_send(record).lesson_id == found.id } if found
          result[list.to_sym] = rows.first(LIMIT).map { |row| method(builder).call(row, row.public_send(record)) }
          result[:"#{list}_more"] = rows.size > LIMIT
        end
        json_response(result)
      end

      def self.figures(row, record)
        { lesson: { number: record.lesson.number, title: record.lesson.title, published: record.lesson.published? },
          answers: row.answers, misses: row.misses, miss_percent: row.miss_percent, learners: row.learners }
      end

      def self.entry(row, record)
        { id: record.id, irish: record.irish, english: record.english }.merge(figures(row, record))
      end

      def self.words_entry(row, word) = entry(row, word)

      def self.phrases_entry(row, phrase)
        rule = row.grammar_rule
        entry(row, phrase).merge(grammar_rule: rule && { id: rule.id, title: rule.title, lesson: rule.lesson.number })
      end

      def self.genders_entry(row, item)
        gender = ({ "m" => "masculine", "f" => "feminine" }[item.gender] if item.gender_card?)
        entry(row, item).merge(marked_noun: item.part_of_speech == "noun", gender: gender)
      end

      def self.noun_forms_entry(row, item)
        entry(row, item).merge(form_kind: row.direction, form: row.form)
      end

      def self.exercises_entry(row, exercise)
        { id: exercise.id, number: exercise.number, prompt: exercise.prompt, answer: exercise.answer.presence }
          .merge(figures(row, exercise))
      end

      private_class_method :figures, :entry, :words_entry, :phrases_entry, :genders_entry, :noun_forms_entry, :exercises_entry
    end
  end
end
