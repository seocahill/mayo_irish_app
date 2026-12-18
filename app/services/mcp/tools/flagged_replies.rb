module Mcp
  module Tools
    # Read-only: the AI tutor's comhrá replies that learners flagged as having
    # wrong Irish, newest first, with what the learner said just before. The
    # same list as the Flagged replies page; learners are never named.
    # Dismissing a flag stays on that page.
    class FlaggedReplies < Base
      DEFAULT_LIMIT = 10
      MAX_LIMIT = 25

      tool_name "flagged_replies"
      description "The AI tutor's conversation (comhrá) replies that learners flagged as having wrong Irish, newest first: " \
                  "when each was flagged, the lesson, what the learner said just before (their own words, or what the " \
                  "recogniser heard if they spoke), the reply's Irish exactly as the tutor wrote it, its English, any note, " \
                  "and which service wrote it. The learner's own words may mention themselves: don't repeat any name. " \
                  "The tutor's Irish is AI-written and is not course material: never copy it " \
                  "into the course, and never correct it yourself; a native speaker decides what the Mayo form is " \
                  "(mayo_forms lists the pairs already set). Learners are not named. Dismissing a flag is done on the " \
                  "Flagged replies page. Optionally only one lesson. Returns up to #{MAX_LIMIT} (default #{DEFAULT_LIMIT}), " \
                  "how many match and how many are flagged in the whole course. Changes nothing."
      annotations(
        title: "Flagged tutor replies",
        read_only_hint: true,
        destructive_hint: false,
        idempotent_hint: true,
        open_world_hint: false
      )
      input_schema(properties: {
        lesson: { type: "integer", description: "Only replies from conversations on this lesson number" },
        limit: { type: "integer", minimum: 1, maximum: MAX_LIMIT, description: "How many to return (1 to #{MAX_LIMIT}, default #{DEFAULT_LIMIT})" }
      })

      def self.call(server_context:, lesson: nil, limit: nil)
        limit = (limit || DEFAULT_LIMIT).to_i.clamp(1, MAX_LIMIT)
        scope = ChatMessage.flagged.where(role: "assistant")
        unless lesson.nil?
          found = Lesson.find_by(number: lesson)
          return error("There is no lesson #{lesson}.") unless found
          scope = scope.joins(:chat_session).where(chat_sessions: { lesson_id: found.id })
        end
        replies = scope.includes(chat_session: %i[lesson chat_messages]).order(flagged_at: :desc, id: :desc).limit(limit).to_a

        json_response(
          total: scope.count, course_wide: ChatMessage.flagged.where(role: "assistant").count,
          replies: replies.map { |reply| describe(reply, learner_turn(reply)) }
        )
      end

      # The learner's turn just before the reply, in the same conversation (as
      # the Flagged replies page picks it, from the preloaded messages).
      def self.learner_turn(reply)
        reply.chat_session.chat_messages.select { |m| m.role == "user" && m.id < reply.id }.max_by(&:id)
      end

      def self.describe(reply, said)
        lesson = reply.chat_session.lesson
        {
          id: reply.id, flagged_at: reply.flagged_at.iso8601,
          lesson: { number: lesson.number, title: lesson.title },
          learner_said: said && { text: said.content, spoken: said.spoken? },
          reply: { irish: reply.content, english: reply.english.presence, note: reply.note.presence, written_by: reply.source.presence }
        }
      end
      private_class_method :learner_turn, :describe
    end
  end
end
