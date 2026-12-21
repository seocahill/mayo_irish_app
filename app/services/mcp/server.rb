module Mcp
  # Builds the MCP server exposing the resource tools. `user` is the admin who
  # authorized the connector; it's passed through as server context. There is
  # deliberately no delete tool — destructive operations stay in the admin UI.
  class Server
    TOOLS = [
      Tools::ListRecords,
      Tools::GetRecord,
      Tools::CreateRecord,
      Tools::UpdateRecord,
      Tools::CaptureIdea,
      Tools::ListIdeas,
      Tools::GetProposal,
      Tools::CommentOnProposal,
      Tools::Respond,
      Tools::AddProposalEvidence,
      Tools::CreateProposal,
      Tools::WhereIsTaught,
      Tools::MayoForms,
      Tools::WhatChanged,
      Tools::SearchCourse,
      Tools::ReviewQueue,
      Tools::CourseGaps,
      Tools::LearnerQuestions,
      Tools::FillQueue,
      Tools::ExerciseWords,
      Tools::RepeatedWords,
      Tools::WhatLearnersMiss,
      Tools::WhatLearnersCantFollow,
      Tools::RecordingsToReview,
      Tools::FlaggedReplies
    ].freeze

    # Sent to the chat app when it connects. The one rule from VISION.md that
    # every write tool must keep.
    INSTRUCTIONS = "Admin tools for the Gaeilge Mhaigh Eo course. Write proposals, comments and notes in " \
                   "English. Never compose, correct or guess Irish: Irish comes only from the course, Abairt, " \
                   "speakers or transcripts, quoted word for word with where it came from. Before proposing " \
                   "anything (create_proposal), check review_queue and get_proposal so nothing is proposed twice. " \
                   "A person decides every proposal; nothing here applies one to a lesson."

    def self.build(user)
      ::MCP::Server.new(
        name: "mayo-irish",
        title: "Gaeilge Mhaigh Eo Admin",
        version: "1.0.0",
        instructions: INSTRUCTIONS,
        tools: TOOLS,
        server_context: { user: user }
      )
    end
  end
end
