require "test_helper"

class LearnerSpeakingTest < ActiveSupport::TestCase
  setup do
    @learner = users(:two)
    @lesson = lessons(:one)
  end

  # Turns of up to 30 seconds each (the most one turn can be).
  def speak(session, seconds, at: Time.current)
    while seconds.positive?
      session.chat_messages.create!(role: "user", content: "a", spoken_seconds: [ seconds, 30 ].min, created_at: at)
      seconds -= 30
    end
  end

  test "minutes match SpokenTime, and the longest chat matches the conversation milestone" do
    conversation = @learner.chat_sessions.create!(lesson: @lesson, kind: :conversation)
    practice = @learner.chat_sessions.create!(lesson: @lesson, kind: :tutor)
    speak(conversation, 30, at: 3.days.ago)
    speak(conversation, 60, at: 2.days.ago)
    speak(practice, 20, at: 1.hour.ago)
    practice.chat_messages.create!(role: "user", content: "typed")        # typed: not counted
    practice.chat_messages.create!(role: "assistant", content: "a reply")
    SpeakingDay.add(@learner, 30)
    SpeakingDay.add(@learner, 30, on: Date.yesterday)
    other = users(:admin).chat_sessions.create!(lesson: @lesson, kind: :conversation)
    speak(other, 600)

    speaking = LearnerSpeaking.new(@learner)

    assert speaking.any?
    assert_equal SpokenTime.new(@learner).minutes, speaking.minutes
    assert_equal 3, speaking.minutes # 110 s with the tutor + 60 s recording
    assert_equal 2, speaking.tutor_minutes
    assert_equal 1, speaking.recording_minutes
    assert_equal [ practice, conversation ], speaking.chats.map(&:session), "newest first, own chats only"
    assert_equal [ 20, 90 ], speaking.chats.map(&:seconds)
    longest = speaking.chats.find(&:longest)
    assert_equal conversation, longest.session
    assert_equal Milestones.new(@learner).send(:longest_conversation_minutes), longest.minutes
  end

  test "a chat in a lesson the learner can't open is listed without its lesson" do
    speak(@learner.chat_sessions.create!(lesson: @lesson, kind: :tutor), 40)
    @lesson.update!(published: false)

    chat = LearnerSpeaking.new(@learner).chats.sole

    assert_nil chat.lesson
    assert_equal 40, chat.seconds
  end

  test "nothing spoken yet" do
    speaking = LearnerSpeaking.new(@learner)

    assert_not speaking.any?
    assert_empty speaking.chats
  end

  test "the split always adds up to the total" do
    speak(@learner.chat_sessions.create!(lesson: @lesson, kind: :tutor), 20)
    SpeakingDay.add(@learner, 20)

    speaking = LearnerSpeaking.new(@learner)

    assert_equal 1, speaking.minutes # 40 s
    assert_equal 1, speaking.tutor_minutes + speaking.recording_minutes

    SpeakingDay.add(@learner, 10, on: Date.yesterday)
    speak(@learner.chat_sessions.find_by!(kind: :tutor), 10) # 30 s with the tutor, 30 s recording
    speaking = LearnerSpeaking.new(@learner)

    assert_equal 1, speaking.minutes
    assert_equal [ 1, 0 ], [ speaking.tutor_minutes, speaking.recording_minutes ]
  end
end
