module Mcp
  module Tools
    # The designer agent's way into the review queue: one proposal, in English,
    # with the evidence behind it, saved in one go as the agent's (origin
    # "designer", status "proposed"). Adds rows only; never touches a lesson.
    # A person decides every proposal (COURSE_DESIGNER.md §8).
    class CreateProposal < Base
      KINDS = (CourseProposal::KINDS - %w[idea]).freeze
      MAX_EVIDENCE = 5
      MAX_PRIORITY = 3

      tool_name "create_proposal"
      description "Put one course proposal into the review queue for a person to decide, with up to " \
                  "#{MAX_EVIDENCE} evidence items saved with it. Write the title, rationale and outline in " \
                  "English only. Never compose, correct or guess Irish: quote Irish only word for word from a " \
                  "source, inside an evidence item that names that source (book and page, Abairt entry and " \
                  "speaker, or a URL). Check review_queue and get_proposal first so nothing is proposed twice. " \
                  "It is marked as the designer agent's, waits behind people's own ideas, and does not change " \
                  "any lesson."
      annotations(
        title: "Create proposal",
        read_only_hint: false,
        destructive_hint: false,
        idempotent_hint: false,
        open_world_hint: false
      )
      input_schema(
        properties: {
          kind: { type: "string", enum: KINDS, description: "What kind of change this proposes" },
          title: { type: "string", maxLength: CourseProposal::TITLE_LENGTH, description: "Short English label" },
          rationale: { type: "string", maxLength: 2000, description: "Why, in English: what the data shows" },
          outline: { type: "string", maxLength: 4000, description: "What would change, in English" },
          priority: { type: "integer", minimum: 0, maximum: MAX_PRIORITY, description: "0 (default) to #{MAX_PRIORITY}, higher is more urgent" },
          lesson_number: { type: "integer", minimum: 1, description: "The lesson it is about, if one" },
          evidence: {
            type: "array", maxItems: MAX_EVIDENCE,
            items: {
              type: "object",
              properties: {
                source: { type: "string", maxLength: 500, description: "Provenance: book and page, Abairt entry and speaker, or URL" },
                quote: { type: "string", maxLength: 2000, description: "Verbatim quote from the source, if any" },
                audio_url: { type: "string", maxLength: 500, description: "http(s) link to audio, if any" }
              },
              required: [ "source" ]
            }
          }
        },
        required: [ "kind", "title", "rationale" ]
      )

      def self.call(kind:, title:, rationale:, server_context:, outline: nil, priority: nil, lesson_number: nil, evidence: nil)
        return error("kind must be one of: #{KINDS.join(", ")}") unless KINDS.include?(kind)
        evidence = Array(evidence)
        return error("At most #{MAX_EVIDENCE} evidence items") if evidence.size > MAX_EVIDENCE
        return error("A rationale is needed: say what the data shows") if rationale.to_s.strip.empty?

        if lesson_number
          lesson = Lesson.find_by(number: lesson_number)
          return error("No lesson number #{lesson_number}") unless lesson
          outline = [ "For lesson #{lesson.number}: #{lesson.title}", outline.to_s.strip.presence ].compact.join("\n")
        end

        proposal = CourseProposal.new(
          kind: kind, status: "proposed", origin: CourseProposal::AGENT_ORIGIN,
          title: title.to_s.squish.truncate(CourseProposal::TITLE_LENGTH, separator: " "), rationale: rationale.to_s.strip, outline: outline.to_s.strip.presence,
          priority: priority.to_i.clamp(0, MAX_PRIORITY)
        )
        evidence.each do |item|
          item = item.to_h.stringify_keys
          proposal.proposal_evidence.build(source: item["source"].to_s.strip, quote: item["quote"].presence,
                                           audio_url: item["audio_url"].to_s.strip.presence)
        end
        return error(messages(proposal)) unless proposal.valid? && proposal.proposal_evidence.all?(&:valid?)

        proposal.save!
        json_response(id: proposal.id, title: proposal.title, kind: proposal.kind, status: proposal.status,
                      origin: proposal.origin, evidence: proposal.proposal_evidence.size)
      end

      def self.messages(proposal)
        (proposal.errors.full_messages +
          proposal.proposal_evidence.each_with_index.flat_map { |e, i| e.errors.full_messages.map { |m| "Evidence #{i + 1}: #{m}" } }).uniq.join(", ")
      end
      private_class_method :messages
    end
  end
end
