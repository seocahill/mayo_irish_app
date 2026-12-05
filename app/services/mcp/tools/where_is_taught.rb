module Mcp
  module Tools
    # Read-only: where a word is taught, heard and practised in the course.
    class WhereIsTaught < Base
      LIMIT = WordLocator::LIMIT

      tool_name "where_is_taught"
      description "Find where a word is taught, heard and reviewed. Give an Irish or English word; " \
                  "returns each matching vocabulary item with its lesson, whether it has a recording, " \
                  "how many Abairt listening clips and quiz questions use it, how learners (not admins) are reviewing it (learners with it in their daily review, how many know it, their answers and misses on its meaning cards in all; counts only, no names), and which lessons " \
                  "use it in a phrase, an exercise or their own text (reading texts, content blocks, introduction transcript, vocabulary notes), the Abairt listening clips whose phrase contains it (with the course word each was found for), and the grammar rules whose title, text or section labels mention it. Shows up to #{LIMIT} matches (substring, case-insensitive for plain letters). Returns the course's own text and learner counts only."
      annotations(
        title: "Where is it taught",
        read_only_hint: true,
        destructive_hint: false,
        idempotent_hint: true,
        open_world_hint: false
      )
      input_schema(properties: { word: { type: "string", description: "An Irish or English word, as typed" } },
                   required: [ "word" ])

      def self.call(word:, server_context:)
        locator = WordLocator.new(word)
        return error("Give a word to look up") unless locator.valid?

        json_response(word: locator.term, matches: locator.matches.map { |m| describe(m) },
                      used_in_phrases: locator.phrase_lessons.map { |l| lesson_json(l) },
                      used_in_exercises: locator.exercise_lessons.map { |l| lesson_json(l) },
                      used_in_texts: locator.text_lessons.map { |l| lesson_json(l) },
                      heard_in_clips: locator.clips.map { |c| clip_json(c) },
                      grammar_rules: locator.grammar_rules.map { |r| { title: r.title, lesson: lesson_json(r.lesson) } })
      end

      def self.describe(match)
        item = match.item
        {
          id: item.id, irish: item.irish, english: item.english,
          lesson: lesson_json(item.lesson),
          has_recording: match.has_recording,
          listening_clips: match.listening_clips,
          quiz_questions: match.quiz_questions,
          learners_reviewing: match.reviewing,
          learners_who_know_it: match.known_by,
          review_answers: match.answers,
          review_misses: match.misses
        }
      end
      private_class_method :describe

      def self.clip_json(clip)
        { id: clip.id, irish: clip.irish, english: clip.english, speaker: clip.speaker_name, hidden: clip.hidden?,
          audio_url: (clip.audio_url if clip.audio_url.to_s.start_with?("https://")),
          found_for: { irish: clip.vocabulary_item.irish, lesson: lesson_json(clip.vocabulary_item.lesson) } }
      end
      private_class_method :clip_json

      def self.lesson_json(lesson)
        { number: lesson.number, title: lesson.title }
      end
      private_class_method :lesson_json
    end
  end
end
