require "test_helper"

class CourseToolCountsTest < ActiveSupport::TestCase
  test "nothing waiting gives no counts and no recordings or slots card" do
    User.pending_approval.update_all(approved: true)
    counts = CourseToolCounts.new

    assert_empty counts.waiting
    assert_equal({ count: 0, lesson: nil }, counts.recordings)
    assert_equal({ count: 0, lesson: nil }, counts.open_slots)
  end

  test "counts open proposals, pending learners, answered questions with no idea yet and flagged replies" do
    CourseProposal.create!(kind: "gap", title: "Weather")
    CourseProposal.create!(kind: "gap", title: "Turf")
    CourseProposal.create!(kind: "gap", title: "Old", status: "dismissed")

    used = question(1, status: "answered")
    question(2, status: "answered")
    question(3, status: "waiting")
    idea = CourseProposal.create!(kind: "gap", title: "From a question", status: "accepted")
    idea.proposal_evidence.create!(source: "Learner question", native_question: used)

    chat = users(:two).chat_sessions.create!(lesson: lessons(:one), kind: :conversation)
    chat.chat_messages.create!(role: "assistant", content: "Go maith", flagged_at: Time.current)
    chat.chat_messages.create!(role: "assistant", content: "Not flagged")

    waiting = CourseToolCounts.new.waiting

    assert_equal 2, waiting[:proposals]
    assert_equal User.pending_approval.count, waiting[:learners]
    assert_equal 1, waiting[:learner_questions]
    assert_equal 1, waiting[:flagged_replies]
  end

  test "counts words with a checked Abairt recording waiting, and leads to the lesson with the most" do
    dog = vocabulary_items(:dog)
    suggestion(dog, 1, check_passed: true)
    suggestion(dog, 2, check_passed: true)
    suggestion(vocabulary_items(:house), 3, check_passed: true)
    suggestion(vocabulary_items(:water), 4, check_passed: false)
    suggestion(vocabulary_items(:book), 5, check_passed: true, status: "approved")

    recordings = CourseToolCounts.new.recordings

    assert_equal 2, recordings[:count], "dog and house, each counted once"
    assert_equal lessons(:one), recordings[:lesson]
  end

  test "a word given its own recording since no longer counts as waiting" do
    dog = vocabulary_items(:dog)
    suggestion(dog, 1, check_passed: true)
    dog.update!(audio_url: "https://example.test/dog.mp3", audio_credit: nil)

    assert_equal({ count: 0, lesson: nil }, CourseToolCounts.new.recordings)

    dog.update!(audio_credit: "Abairt")
    assert_equal 1, CourseToolCounts.new.recordings[:count], "a recording taken from Abairt can still be changed"
  end

  test "open slots left on a published lesson don't count as drafts needing Irish" do
    slot = lessons(:one).lesson_slots.new(slot_type: "dialogue", spec: "At the bog")
    slot.save!(validate: false)

    assert_equal({ count: 0, lesson: nil }, CourseToolCounts.new.open_slots)
  end

  test "counts open slots and leads to the draft with the oldest" do
    draft = Lesson.create!(number: 901, title: "Draft", position: 901, published: false)
    draft.lesson_slots.create!(slot_type: "dialogue", spec: "At the shop", created_at: 2.days.ago)
    draft.lesson_slots.create!(slot_type: "dialogue", spec: "At the well")

    slots = CourseToolCounts.new.open_slots

    assert_equal 2, slots[:count]
    assert_equal draft, slots[:lesson]
  end

  private

  def question(id, **attrs)
    NativeQuestion.create!(user: users(:two), abairt_question_id: id, audio_url: "https://abairt.test/q#{id}", **attrs)
  end

  def suggestion(item, id, **attrs)
    item.recording_suggestions.create!(abairt_entry_id: id, irish: item.irish, audio_url: "https://clips.test/#{id}",
                                       speaker_name: "Speaker #{id}", **attrs)
  end
end
