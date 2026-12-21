require "test_helper"

class Mcp::RespondTest < ActiveSupport::TestCase
  Admin = Struct.new(:email_address)

  setup do
    @p = CourseProposal.create!(kind: "gap", title: "Weather words", rationale: "missed often")
    @ctx = { user: Admin.new("darren@example.ie") }
  end

  def call(**args) = Mcp::Tools::Respond.call(server_context: @ctx, **args)
  def body(res) = JSON.parse(res.content.first[:text])

  test "each decision from an allowed state records the status and who decided, and touches no lesson" do
    lessons_before = Lesson.maximum(:updated_at)
    { "discuss" => "discussing", "defer" => "deferred", "reopen" => "proposed", "dismiss" => "dismissed" }.each do |decision, status|
      res = call(id: @p.id, decision: decision)
      assert_not res.error?, decision
      assert_equal status, @p.reload.status
      assert_equal status, body(res)["status"]
    end
    assert_equal "darren", @p.decided_by
    assert @p.decided_at.present?
    assert_equal lessons_before, Lesson.maximum(:updated_at)
  end

  test "the note is saved word for word as a comment by the decider" do
    res = nil
    assert_difference -> { ProposalComment.count }, 1 do
      res = call(id: @p.id, decision: "discuss", note: " Ask Mairéad first ")
    end
    c = @p.proposal_comments.sole
    assert_equal [ "darren", "Ask Mairéad first" ], [ c.author, c.body ]
    assert_equal c.id, body(res)["comment_id"]
  end

  test "a decision not possible now is refused with the ones that are, and saves no note" do
    @p.update!(status: "dismissed")
    assert_no_difference -> { ProposalComment.count } do
      res = call(id: @p.id, decision: "discuss", note: "x")
      assert res.error?
      assert_includes res.content.first[:text], "Possible now: reopen"
    end
    assert_equal "dismissed", @p.reload.status
  end

  test "an applied proposal can't be decided" do
    @p.update!(status: "applied")
    res = call(id: @p.id, decision: "dismiss")
    assert res.error?
    assert_includes res.content.first[:text], "none"
    assert_equal "applied", @p.reload.status
  end

  test "asking again for the status it already has changes nothing" do
    call(id: @p.id, decision: "defer", note: "later")
    decided_at = @p.reload.decided_at
    assert_no_difference -> { ProposalComment.count } do
      res = call(id: @p.id, decision: "defer", note: "later")
      assert_not res.error?
      assert body(res)["unchanged"]
    end
    assert_equal decided_at, @p.reload.decided_at
  end

  test "unknown proposal, unknown decision and an over-long note are refused" do
    assert_no_difference -> { ProposalComment.count } do
      assert call(id: 0, decision: "dismiss").error?
      assert call(id: @p.id, decision: "apply").error?
      assert call(id: @p.id, decision: "discuss", note: "x" * 2001).error?
    end
    assert_equal "proposed", @p.reload.status
  end

  test "without a signed-in user the decider is recorded as mcp" do
    @ctx = { user: nil }
    call(id: @p.id, decision: "discuss")
    assert_equal "mcp", @p.reload.decided_by
  end

  test "a new note on an unchanged decision is still kept" do
    call(id: @p.id, decision: "discuss")
    assert_difference -> { ProposalComment.count }, 1 do
      res = call(id: @p.id, decision: "discuss", note: "ask the speaker")
      assert body(res)["unchanged"]
      assert body(res)["comment_id"]
    end
  end

  test "reopen on an open proposal changes nothing, and a blank note saves no comment" do
    assert_no_difference -> { ProposalComment.count } do
      res = call(id: @p.id, decision: "reopen", note: "   ")
      assert_not res.error?
      assert body(res)["unchanged"]
    end
    assert_equal "proposed", @p.reload.status
    assert_nil @p.decided_by
  end

  test "accept works from the chat app too, and an accepted proposal can only be reopened" do
    res = call(id: @p.id, decision: "accept", note: "yes, for lesson 3")
    assert_equal [ "accepted", [ "reopen" ] ], body(res).values_at("status", "possible_now")
    assert_equal "darren", @p.reload.decided_by
    assert call(id: @p.id, decision: "dismiss").error?
  end
end
