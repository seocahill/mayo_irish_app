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
      Tools::AddProposalEvidence,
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

    def self.build(user)
      ::MCP::Server.new(
        name: "mayo-irish",
        title: "Gaeilge Mhaigh Eo Admin",
        version: "1.0.0",
        tools: TOOLS,
        server_context: { user: user }
      )
    end
  end
end
