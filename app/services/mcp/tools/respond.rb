module Mcp
  module Tools
    # Decides one proposal from the chat app, the same decisions as the buttons
    # on the Proposals page, with an optional note kept as a comment. Changes
    # only the proposal's own status; never touches a lesson.
    class Respond < Base
      tool_name "respond"
      description "Record a person's decision on one course proposal: #{CourseProposal::DECISIONS.keys.join(", ")} " \
                  "(the same choices as on the Proposals page), with an optional one-line note saved word for word " \
                  "as a comment. Before calling it, read the proposal back to the person in one line and ask which " \
                  "decision they want; never decide on your own. It changes only the proposal's status and records " \
                  "who decided; it does not change any lesson. If that decision isn't possible now, it says which are."
      annotations(
        title: "Respond to proposal",
        read_only_hint: false,
        destructive_hint: false,
        idempotent_hint: true,
        open_world_hint: false
      )
      input_schema(
        properties: { id: { type: "integer", description: "Proposal id" },
                      decision: { type: "string", enum: CourseProposal::DECISIONS.keys, description: "The person's decision" },
                      note: { type: "string", maxLength: 2000, description: "Optional note, in the person's own words" } },
        required: [ "id", "decision" ]
      )

      def self.call(id:, decision:, server_context:, note: nil)
        proposal = CourseProposal.find_by(id: id)
        return error("No proposal with id #{id}") unless proposal
        return error("Unknown decision. Choose one of: #{CourseProposal::DECISIONS.keys.join(", ")}") unless CourseProposal::DECISIONS.key?(decision)

        who = server_context[:user]&.email_address.to_s.split("@").first.presence || "mcp"
        # Asking again for the status it already has leaves the decision as it
        # was; a new note is still kept, but a retry doesn't repeat it.
        if proposal.status == CourseProposal::DECISIONS[decision]
          last = proposal.proposal_comments.last
          repeat = note.blank? || (last && last.author == who && last.body == note.to_s.strip)
          comment = proposal.proposal_comments.create(author: who, body: note.to_s.strip) unless repeat
          return error(comment.errors.full_messages.join(", ")) if comment && !comment.persisted?
          return result(proposal, unchanged: true, comment_id: comment&.id)
        end
        unless proposal.decisions.include?(decision)
          allowed = proposal.decisions.presence&.join(", ") || "none (it has already changed the course)"
          return error("Can't #{decision} a proposal that is #{proposal.status}. Possible now: #{allowed}")
        end

        comment = proposal.proposal_comments.build(author: who, body: note.to_s.strip) if note.present?
        return error(comment.errors.full_messages.join(", ")) if comment && !comment.valid?

        CourseProposal.transaction do
          proposal.decide!(decision, by: who)
          comment&.save!
        end
        result(proposal, unchanged: false, comment_id: comment&.id)
      end

      def self.result(proposal, unchanged:, comment_id: nil)
        json_response({ id: proposal.id, title: proposal.title, status: proposal.status, decided_by: proposal.decided_by,
                        unchanged: unchanged, comment_id: comment_id, possible_now: proposal.decisions }.compact)
      end
      private_class_method :result
    end
  end
end
