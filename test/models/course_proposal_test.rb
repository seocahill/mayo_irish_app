require "test_helper"

class CourseProposalTest < ActiveSupport::TestCase
  test "validates kind and status" do
    assert_not CourseProposal.new(kind: "nope", title: "x").valid?
    assert_not CourseProposal.new(kind: "gap", title: "x", status: "nope").valid?
    assert CourseProposal.new(kind: "gap", title: "x").valid?
  end

  test "pending excludes decided proposals; ordered puts high priority first" do
    a = CourseProposal.create!(kind: "gap", title: "a", priority: 1)
    CourseProposal.create!(kind: "gap", title: "b", status: "dismissed")
    b = CourseProposal.create!(kind: "gap", title: "c", priority: 3)
    assert_equal [ a, b ].sort_by(&:id), CourseProposal.pending.order(:id).to_a
    assert_equal [ b, a ], CourseProposal.pending.ordered.to_a
  end

  test "accept is offered first on open proposals and records who accepted" do
    p = CourseProposal.create!(kind: "gap", title: "Weather")
    assert_equal %w[accept discuss defer dismiss], p.decisions
    assert p.decide!("accept", by: "darren")
    assert_equal [ "accepted", "darren" ], [ p.status, p.decided_by ]
    assert p.decided_at.present?
    assert_equal %w[reopen], p.decisions, "an accepted proposal can be reopened while not applied"
    assert_not p.decide!("dismiss", by: "darren")
    assert p.decide!("reopen", by: "darren")
    assert_equal [ "proposed", nil ], [ p.reload.status, p.decided_by ]
  end

  test "accept works from each open status and from a parked one only after reopening" do
    CourseProposal::OPEN_STATUSES.each do |status|
      p = CourseProposal.create!(kind: "gap", title: status, status: status)
      assert p.decide!("accept", by: "x"), status
    end
    parked = CourseProposal.create!(kind: "gap", title: "later", status: "deferred")
    assert_not parked.decide!("accept", by: "x")
  end

  test "an applied or edited proposal cannot be accepted or reopened" do
    %w[applied edited].each do |status|
      p = CourseProposal.create!(kind: "gap", title: status, status: status)
      assert_empty p.decisions
      assert_not p.decide!("accept", by: "x")
      assert_equal status, p.reload.status
    end
  end
end
