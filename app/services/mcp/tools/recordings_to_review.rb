module Mcp
  module Tools
    # Read-only: the Abairt recordings already found for one lesson's words and
    # waiting for an editor, as the lesson's Abairt recordings page lists them.
    # It never searches Abairt (that stays on the page, a word at a time) and
    # never approves or rejects a suggestion.
    class RecordingsToReview < Base
      tool_name "recordings_to_review"
      description "For one lesson, the real Mayo recordings from Abairt already found for its words and waiting for an " \
                  "editor's decision: the same suggestions as the lesson's Abairt recordings page, best first (the ones " \
                  "ABAIR's recogniser confirmed first, then in the order they were ranked). Lists the words that can take " \
                  "an Abairt recording (those without a recording an editor uploaded or linked), drafts included. Returns " \
                  "lesson (number, title, published), review_page (the path of that page), words_searched and words_waiting " \
                  "(how many words have been searched and how many have a suggestion waiting), checked_waiting (how many " \
                  "words have a confirmed suggestion waiting: the count on the page's approve-all button), and words. " \
                  "Each word has id, irish and english exactly as stored, in_use (the speaker credited for the Abairt " \
                  "recording the word uses now, null when it has none), searched (false when nobody has opened the page " \
                  "for it yet, so it has no suggestions until then) and suggestions: id, abairt_entry_id, irish and english " \
                  "as Abairt gives them, speaker (name and dialect, either may be null), check_passed (whether ABAIR's " \
                  "recogniser heard the word), heard (what it heard, null when not checked) and audio_url. With " \
                  "waiting_only, only words with a suggestion waiting. This never searches Abairt and changes nothing: " \
                  "approving or setting one aside stays on the review page."
      annotations(
        title: "Recordings to review",
        read_only_hint: true,
        destructive_hint: false,
        idempotent_hint: true,
        open_world_hint: false
      )
      input_schema(properties: {
                     lesson: { type: "integer", description: "The lesson number" },
                     waiting_only: { type: "boolean", description: "Only words with a suggestion waiting; default false" }
                   },
                   required: [ "lesson" ])

      def self.call(lesson:, server_context:, waiting_only: false)
        found = Lesson.find_by(number: lesson)
        return error("There is no lesson #{lesson}.") unless found

        words = found.words_open_to_abairt_recordings
        waiting = RecordingSuggestion.pending.where(vocabulary_item_id: words.map(&:id)).best_first.group_by(&:vocabulary_item_id)
        listed = waiting_only ? words.select { |word| waiting.key?(word.id) } : words

        json_response(
          lesson: { number: found.number, title: found.title, published: found.published? },
          review_page: Rails.application.routes.url_helpers.lesson_recording_suggestions_path(found),
          words_searched: words.count { |word| word.recordings_searched_at.present? },
          words_waiting: waiting.size,
          checked_waiting: waiting.count { |_, suggestions| suggestions.any?(&:check_passed) },
          words: listed.map { |word| word_entry(word, waiting.fetch(word.id, [])) }
        )
      end

      def self.word_entry(word, suggestions)
        { id: word.id, irish: word.irish, english: word.english, in_use: word.audio_credit.presence,
          searched: word.recordings_searched_at.present?,
          suggestions: suggestions.map { |suggestion| suggestion_entry(suggestion) } }
      end

      def self.suggestion_entry(suggestion)
        { id: suggestion.id, abairt_entry_id: suggestion.abairt_entry_id, irish: suggestion.irish, english: suggestion.english,
          speaker: { name: suggestion.speaker_name.presence, dialect: suggestion.speaker_dialect.presence },
          check_passed: suggestion.check_passed, heard: suggestion.heard.presence, audio_url: suggestion.audio_url }
      end

      private_class_method :word_entry, :suggestion_entry
    end
  end
end
