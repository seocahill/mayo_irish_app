module Mcp
  # Builds the MCP server exposing the resource tools. `user` is the person who
  # authorized the connector; it's passed through as server context. Admins get
  # every tool; editors (course designers) get only EDITOR_TOOLS, never the
  # generic record tools or create_proposal (#445). There is deliberately no
  # delete tool — destructive operations stay in the admin UI.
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
      Tools::SearchAbairt,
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

    # What an editor (a course designer) reaches: the course-design tools and
    # the read-only reports. An allow-list, so a tool added to TOOLS later stays
    # admin-only until someone decides editors should have it. Left out on
    # purpose: list_records, get_record, create_record and update_record (they
    # read and write lessons, words and grammar directly) and create_proposal
    # (the designer agent's tool). An editor's server doesn't list them, so a
    # call to one is refused as an unknown tool.
    EDITOR_TOOLS = [
      Tools::CaptureIdea,
      Tools::ListIdeas,
      Tools::GetProposal,
      Tools::CommentOnProposal,
      Tools::Respond,
      Tools::AddProposalEvidence,
      Tools::WhereIsTaught,
      Tools::MayoForms,
      Tools::WhatChanged,
      Tools::SearchCourse,
      Tools::SearchAbairt,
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

    # The same rule for an editor's narrower server, which has no create_proposal.
    EDITOR_INSTRUCTIONS = "Course-design tools for the Gaeilge Mhaigh Eo course. Write comments, evidence and notes " \
                          "in English. Never compose, correct or guess Irish: Irish comes only from the course, " \
                          "Abairt, speakers or transcripts, quoted word for word with where it came from. Before " \
                          "capturing an idea, check review_queue and list_ideas so nothing is suggested twice. " \
                          "A person decides every proposal; nothing here applies one to a lesson."

    def self.build(user)
      ::MCP::Server.new(
        name: "mayo-irish",
        title: user&.admin? ? "Gaeilge Mhaigh Eo Admin" : "Gaeilge Mhaigh Eo Course Design",
        version: "1.0.0",
        instructions: user&.admin? ? INSTRUCTIONS : EDITOR_INSTRUCTIONS,
        tools: tools_for(user),
        server_context: { user: user }
      )
    end

    def self.tools_for(user)
      user&.admin? ? TOOLS : EDITOR_TOOLS
    end
  end
end
