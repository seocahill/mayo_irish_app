require "test_helper"

class Mcp::CreateProposalTest < ActiveSupport::TestCase
  def call(**args)
    Mcp::Tools::CreateProposal.call(server_context: { user: nil }, **args)
  end

  def body(res) = JSON.parse(res.content.first[:text])

  test "creates a proposed designer proposal with its evidence and touches no lesson" do
    lesson_before = lessons(:one).updated_at
    res = nil
    assert_difference -> { CourseProposal.count } => 1, -> { ProposalEvidence.count } => 2 do
      res = call(kind: "revise_lesson", title: "  Lesson 1 needs   weather words ", rationale: "Missed by 4 learners",
                 outline: "Add two example sentences", priority: 2, lesson_number: 1,
                 evidence: [ { "source" => "what_learners_miss", "quote" => nil },
                             { source: "Erris p. 40", quote: " Tá sé fliuch ", audio_url: "https://abairt.ie/a.mp3" } ])
    end
    assert_not res.error?
    p = CourseProposal.find(body(res)["id"])
    assert_equal [ "proposed", "designer", "revise_lesson", 2 ], [ p.status, p.origin, p.kind, p.priority ]
    assert_equal "Lesson 1 needs weather words", p.title
    assert_equal "For lesson 1: Lesson One\nAdd two example sentences", p.outline
    assert_equal " Tá sé fliuch ", p.proposal_evidence.last.quote, "quotes are kept verbatim"
    assert_nil p.decided_by
    assert_equal lesson_before, lessons(:one).reload.updated_at
  end

  test "evidence is optional and priority is clamped" do
    res = call(kind: "gap", title: "Numbers", rationale: "No lesson teaches numbers above ten", priority: 99)
    assert_not res.error?
    assert_equal 3, CourseProposal.find(body(res)["id"]).priority
  end

  test "rejects idea and unknown kinds" do
    assert_no_difference -> { CourseProposal.count } do
      assert call(kind: "idea", title: "x", rationale: "y").error?
      assert call(kind: "rewrite_everything", title: "x", rationale: "y").error?
    end
  end

  test "caps evidence at five" do
    six = Array.new(6) { |i| { source: "s#{i}" } }
    assert_no_difference -> { CourseProposal.count } do
      assert call(kind: "gap", title: "x", rationale: "y", evidence: six).error?
    end
  end

  test "saves nothing when one evidence item is bad" do
    assert_no_difference [ "CourseProposal.count", "ProposalEvidence.count" ] do
      res = call(kind: "gap", title: "x", rationale: "y", evidence: [ { source: "ok" }, { source: "z", audio_url: "ftp://x" } ])
      assert res.error?
      assert_includes res.content.first[:text], "Evidence 2"
      assert call(kind: "gap", title: "x", rationale: "y", evidence: [ { source: " " } ]).error?
    end
  end

  test "rejects a blank title or rationale and an unknown lesson" do
    assert_no_difference -> { CourseProposal.count } do
      assert call(kind: "gap", title: " ", rationale: "y").error?
      assert call(kind: "gap", title: "x", rationale: "  ").error?
      assert call(kind: "gap", title: "x", rationale: "y", lesson_number: 999).error?
    end
  end

  test "get_proposal and review_queue show it as the agent's, after people's ideas" do
    idea = CourseProposal.capture("my own idea", origin: "darren").tap(&:save!)
    id = body(call(kind: "gap", title: "Agent one", rationale: "data", outline: "plan", priority: 3))["id"]
    got = body(Mcp::Tools::GetProposal.call(id: id, server_context: {}))
    assert_equal [ "designer", "plan", 3 ], got.values_at("origin", "outline", "priority")
    queue = body(Mcp::Tools::ReviewQueue.call(server_context: {}))["next"]
    assert_equal [ idea.id, id ], queue.map { |q| q["id"] }.first(2)
    assert_equal false, queue.second["from_a_person"]
  end
end
