require "test_helper"

class Mcp::FlaggedRepliesTest < ActiveSupport::TestCase
  def call(**args)
    res = Mcp::Tools::FlaggedReplies.call(server_context: {}, **args)
    [ res, (JSON.parse(res.content.first[:text]) unless res.error?) ]
  end

  setup do
    @chat = users(:two).chat_sessions.create!(lesson: lessons(:one), kind: :conversation)
  end

  def exchange(said, reply, chat: @chat, flagged_at: Time.current, **attrs)
    chat.chat_messages.create!(role: "user", content: said, spoken_seconds: attrs.delete(:spoken_seconds))
    chat.chat_messages.create!(role: "assistant", content: reply, flagged_at: flagged_at, **attrs)
  end

  test "lists flagged replies newest first with the learner's turn before, never the learner" do
    older = exchange("Dia dhuit", "Dia is Muire dhuit", flagged_at: 2.days.ago, english: "Hello to you", note: "A greeting", source: "openai")
    exchange("Cén chaoi?", "Not flagged", flagged_at: nil)
    newer = exchange("Tá mé go maith", "Go maith", flagged_at: 1.hour.ago, spoken_seconds: 4, source: "abair")

    res, data = call

    assert_not res.error?
    assert_equal 2, data["total"]
    assert_equal 2, data["course_wide"]
    assert_equal [ newer.id, older.id ], data["replies"].map { |r| r["id"] }
    first, second = data["replies"]
    assert_equal({ "text" => "Tá mé go maith", "spoken" => true }, first["learner_said"])
    assert_equal({ "irish" => "Go maith", "english" => nil, "note" => nil, "written_by" => "abair" }, first["reply"])
    assert_equal({ "text" => "Dia dhuit", "spoken" => false }, second["learner_said"])
    assert_equal({ "irish" => "Dia is Muire dhuit", "english" => "Hello to you", "note" => "A greeting", "written_by" => "openai" }, second["reply"])
    assert_equal({ "number" => lessons(:one).number, "title" => lessons(:one).title }, second["lesson"])
    assert_not_includes res.content.first[:text], users(:two).email_address
    assert_not_includes res.content.first[:text], "Not flagged"
  end

  test "the learner's turn is the one just before the reply in the same conversation" do
    exchange("First", "First reply", flagged_at: nil)
    reply = exchange("Second", "Second reply")
    @chat.chat_messages.create!(role: "user", content: "After")
    other = users(:two).chat_sessions.create!(lesson: lessons(:one), kind: :conversation)
    other.chat_messages.create!(role: "user", content: "Elsewhere")

    _, data = call

    assert_equal [ reply.id ], data["replies"].map { |r| r["id"] }
    assert_equal "Second", data["replies"].first.dig("learner_said", "text")
  end

  test "a reply with no learner turn before it has none" do
    reply = @chat.chat_messages.create!(role: "assistant", content: "Fáilte", flagged_at: Time.current)

    _, data = call

    assert_equal reply.id, data["replies"].first["id"]
    assert_nil data["replies"].first["learner_said"]
  end

  test "can keep to one lesson and limit how many" do
    other_lesson = Lesson.create!(number: 98, title: "Other", lesson_type: "curriculum", position: 98, published: true)
    other = users(:two).chat_sessions.create!(lesson: other_lesson, kind: :conversation)
    exchange("a", "One")
    exchange("b", "Two", chat: other)
    exchange("c", "Three", flagged_at: 1.minute.ago)

    _, data = call(lesson: lessons(:one).number, limit: 1)

    assert_equal 2, data["total"]
    assert_equal 3, data["course_wide"]
    assert_equal [ "One" ], data["replies"].map { |r| r.dig("reply", "irish") }
  end

  test "an unknown lesson is an error" do
    res, = call(lesson: 9999)

    assert res.error?
    assert_includes res.content.first[:text], "no lesson 9999"
  end

  test "is read-only" do
    assert Mcp::Tools::FlaggedReplies.annotations_value.read_only_hint
  end
end
