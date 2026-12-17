module Mcp
  module Tools
    # Read-only: the Phrases learners couldn't make out and Conversations
    # learners couldn't follow reports (HardClips, HardRecordings), as counts only; no
    # learner is named. The listening half of what_learners_miss.
    class WhatLearnersCantFollow < Base
      LIMIT = HardClips::LIMIT
      KINDS = %w[clips recordings].freeze

      tool_name "what_learners_cant_follow"
      description "The Mayo speakers' phrases (listening clips) learners most often said they couldn't make out, and the " \
                  "whole recordings (a conversation or story from Abairt, behind the clips) they most often said they " \
                  "couldn't follow yet, hardest first: the same lists as the Phrases learners couldn't make out and " \
                  "Conversations learners couldn't follow pages. These are the learners' own answers after listening, one " \
                  "per learner per clip or recording (their latest), not a test. Counts approved learners only (not " \
                  "admins), and only clips still listed (a hidden clip is already dealt with) and recordings behind one. " \
                  "Returns clips and recordings (each up to #{LIMIT}, with clips_more and recordings_more true when more " \
                  "were found); kind picks just one list. Each has answers, not_yet and not_yet_percent. A clip also has " \
                  "its id, irish and english exactly as stored, speaker (name and dialect, either may be null), recording " \
                  "(abairt_recording_id and title, null when not known), word (the course word it was found for: id, " \
                  "irish, english) and lesson (number, title, published). A recording has abairt_recording_id, title " \
                  "(null when none), lesson (the first lesson in the course that leads to it) and questions (how many " \
                  "comprehension questions it has for learners). With lesson, only clips found for that lesson's words " \
                  "and recordings behind one of them. Drafts are included. A hard clip or recording may need a slower " \
                  "or clearer recording, a place later in the course, questions to guide the ear or a transcript check: " \
                  "that is the designer's call. Changes nothing."
      annotations(
        title: "What learners can't follow",
        read_only_hint: true,
        destructive_hint: false,
        idempotent_hint: true,
        open_world_hint: false
      )
      input_schema(properties: {
                     lesson: { type: "integer", description: "Only clips found for this lesson number's words, and the recordings behind them" },
                     kind: { type: "string", enum: KINDS, description: "Only clips or recordings; default both" }
                   })

      def self.call(server_context:, lesson: nil, kind: nil)
        return error("kind must be one of #{KINDS.join(', ')}.") unless kind.nil? || KINDS.include?(kind)

        unless lesson.nil?
          found = Lesson.find_by(number: lesson)
          return error("There is no lesson #{lesson}.") unless found
        end

        result = {}
        if kind.nil? || kind == "clips"
          rows = HardClips.new(limit: nil).rows
          rows = rows.select { |row| row.clip.vocabulary_item.lesson_id == found.id } if found
          result[:clips] = rows.first(LIMIT).map { |row| clip_entry(row) }
          result[:clips_more] = rows.size > LIMIT
        end
        if kind.nil? || kind == "recordings"
          rows = HardRecordings.new(limit: nil).rows
          if found
            ids = recording_ids_in(found)
            rows = rows.select { |row| ids.include?(row.recording_id) }
          end
          result[:recordings] = rows.first(LIMIT).map { |row| recording_entry(row) }
          result[:recordings_more] = rows.size > LIMIT
        end
        json_response(result)
      end

      def self.figures(row)
        { answers: row.answers, not_yet: row.not_yet, not_yet_percent: row.not_yet_percent }
      end

      def self.lesson_entry(lesson)
        { number: lesson.number, title: lesson.title, published: lesson.published? }
      end

      def self.clip_entry(row)
        clip = row.clip
        item = clip.vocabulary_item
        { id: clip.id, irish: clip.irish, english: clip.english,
          speaker: { name: clip.speaker_name.presence, dialect: clip.speaker_dialect.presence },
          recording: clip.abairt_recording_id && { abairt_recording_id: clip.abairt_recording_id, title: clip.abairt_recording_title.presence },
          word: { id: item.id, irish: item.irish, english: item.english },
          lesson: lesson_entry(item.lesson) }.merge(figures(row))
      end

      def self.recording_entry(row)
        { abairt_recording_id: row.recording_id, title: row.title.presence, lesson: lesson_entry(row.lesson),
          questions: row.questions }.merge(figures(row))
      end

      # The recordings behind a listed clip found for one of the lesson's words.
      def self.recording_ids_in(lesson)
        ListeningClip.listed.joins(:vocabulary_item).where(vocabulary_items: { lesson_id: lesson.id })
                     .where.not(abairt_recording_id: nil).distinct.pluck(:abairt_recording_id).to_set
      end

      private_class_method :figures, :lesson_entry, :clip_entry, :recording_entry, :recording_ids_in
    end
  end
end
