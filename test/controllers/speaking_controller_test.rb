require "test_helper"

class SpeakingControllerTest < ActionDispatch::IntegrationTest
  setup do
    @learner = users(:two)
    @lesson = lessons(:one)
  end

  test "signed-out visitors are sent to sign in" do
    get speaking_path

    assert_redirected_to new_session_path
  end

  test "before any speaking it says how to start" do
    sign_in_as(@learner)

    get speaking_path

    assert_response :success
    assert_select "title", /Your speaking/
    assert_select "h1", "Your speaking"
    assert_select "div", text: /haven't spoken any Irish in the app yet/
    assert_select "a[href=?]", lessons_path, text: "Pick a lesson"
  end

  test "shows minutes spoken and each spoken chat, linking to its lesson's chat, with the longest marked" do
    conversation = @learner.chat_sessions.create!(lesson: @lesson, kind: :conversation)
    practice = @learner.chat_sessions.create!(lesson: @lesson, kind: :tutor)
    4.times { conversation.chat_messages.create!(role: "user", content: "a", spoken_seconds: 30, created_at: 2.days.ago) }
    practice.chat_messages.create!(role: "user", content: "a", spoken_seconds: 10)
    SpeakingDay.add(@learner, 30)
    sign_in_as(@learner)

    get speaking_path

    assert_select "p", text: /3\s+minutes of Irish spoken/
    assert_select "p", text: "2 with the tutor, 1 recording yourself (Say it cards, shadowing and the word list)."
    assert_select "section[aria-labelledby=speaking-chats-heading] li", 2
    assert_select "li:nth-child(1)" do
      assert_select "a[href=?]", lesson_chat_path(@lesson), text: @lesson.display_title
      assert_select "span", text: /Practice/
      assert_select "span", text: "Under a minute of your speech"
      assert_select ".chip", count: 0
    end
    assert_select "li:nth-child(2)" do
      assert_select "a[href=?]", lesson_conversation_path(@lesson)
      assert_select "span", text: /Conversation · last spoke 2 days ago/
      assert_select "span", text: "2 minutes of your speech"
      assert_select ".chip", text: "Longest"
    end
  end

  test "recording yourself alone counts, with no chats listed" do
    SpeakingDay.add(@learner, 30)
    sign_in_as(@learner)

    get speaking_path

    assert_select "p", text: /1\s+minute of Irish spoken/
    assert_select "p", text: /haven't spoken in a chat with the tutor yet/
  end

  test "a chat in a lesson the learner can't open is not named or linked" do
    @learner.chat_sessions.create!(lesson: @lesson, kind: :tutor).chat_messages.create!(role: "user", content: "a", spoken_seconds: 20)
    @lesson.update!(published: false)
    sign_in_as(@learner)

    get speaking_path

    assert_select "span", text: "A lesson that isn't in the course just now"
    assert_select "a[href=?]", lesson_chat_path(@lesson), count: 0
  end

  test "Today links to Your speaking" do
    sign_in_as(@learner)

    get root_path

    assert_select "a[href=?]", speaking_path, text: "Your speaking"
  end
end
