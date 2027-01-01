require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "signed-out visitors are led to signing in and the guide, not registering" do
    get root_path

    assert_response :success
    assert_select "p", text: /Invite only/
    [ new_session_path, guide_path ].each do |path|
      assert_select "main a[href=?]", path
    end
    assert_select "main a[href=?]", new_registration_path, count: 0
  end

  test "every page starts with a skip link to the main content" do
    get root_path

    assert_select "a[href='#main']", text: "Skip to main content"
    assert_select "main#main"
    assert_operator response.body.index('href="#main"'), :<, response.body.index("<header")
  end

  test "learners who have not onboarded are sent to onboarding" do
    sign_in_as(users(:newcomer))
    get root_path
    assert_redirected_to new_onboarding_path
  end

  test "Today carries a hidden install card for the browser to reveal" do
    sign_in_as(users(:two))
    get root_path

    assert_select "section[data-controller=install][hidden]" do
      assert_select "[data-install-target=ios]"
      assert_select "[data-install-target=android]"
      assert_select "button[data-action='install#dismiss']"
    end
  end

  test "Today puts known words in proportion to the words in the course" do
    user = users(:two)
    lesson = lessons(:one)
    QuizQuestion.sync_for(lesson)
    lesson.quiz_questions.each do |q|
      QuizReview.create!(user: user, quiz_question: q, box: 3, fsrs_state: 2, stability: 7.0, due_at: 2.days.from_now)
    end
    sign_in_as(user)
    get root_path

    total = DailyPath.new(user).course_words
    assert_operator DailyPath.new(user).known_words, :>, 0
    assert_select "li", text: /of #{total} in the course/
    assert_response :success
  end

  test "Today's progress numbers are set as figures, not in the display serif" do
    user = users(:two)
    # An answer this week, so all four numbers show (answers this week hides at zero).
    user.review_logs.create!(prompt: "p", correct: true, box_before: 1, box_after: 2, answered_at: Time.current)
    sign_in_as(user)
    get root_path

    assert_select "#progress-heading ~ div span.stat-figure", 4
    assert_select "#progress-heading ~ div span.font-display", 0
  end

  test "Today shows review answers given this week, and hides the count when there are none" do
    user = users(:two)
    user.review_logs.delete_all
    sign_in_as(user)
    get root_path
    assert_select "p", text: /review answers? this week/, count: 0

    2.times { user.review_logs.create!(prompt: "p", correct: true, box_before: 1, box_after: 2, answered_at: Time.current) }
    user.review_logs.create!(prompt: "miss", correct: false, box_before: 2, box_after: 1, answered_at: Time.current)
    user.review_logs.create!(prompt: "old", correct: true, box_before: 1, box_after: 2, answered_at: 3.weeks.ago)
    get root_path
    assert_select "p", text: /3\s+review answers this week\s+·\s+2 right/
  end

  test "Today shows a time per step and trims the list to the minutes chosen" do
    sign_in_as(users(:two))
    get root_path

    assert_select "form[action=?] button", daily_time_path, text: "10 min"
    assert_select "button[aria-pressed=true]", count: 0
    assert_select "span", text: /about \d+ minutes?/
    assert_select "a[href=?]", lesson_conversation_path(lessons(:one))

    get root_path(minutes: 5)

    assert_select "button[aria-pressed=true]", text: "5 min"
    assert_select "a[href=?]", lesson_conversation_path(lessons(:one)), count: 0
    assert_select "a[href=?]", lesson_path(lessons(:one))
    assert_select "button", text: "Show everything"
  end

  test "Today says how much of the time picked is done, and when it all is" do
    learner = users(:two)
    learner.update!(daily_minutes: 10)
    sign_in_as(learner)

    get root_path
    assert_select "#today-minutes", count: 0

    ListeningDay.add(learner, 7 * 60)
    get root_path
    assert_select "#today-minutes", text: "About 7 of your 10 minutes today"

    SpeakingDay.add(learner, 30)
    ListeningDay.add(learner, 150)
    get root_path
    assert_select "#today-minutes", text: "That's your 10 minutes for today. Anything more is extra."
    assert_select "a[href=?]", lesson_path(lessons(:one)) # the list stays usable

    get root_path(minutes: 20)
    assert_select "#today-minutes", text: "About 10 of your 20 minutes today"
  end

  test "with no time picked, Today says only how many minutes so far" do
    learner = users(:two)
    sign_in_as(learner)
    ListeningDay.add(learner, 60)

    get root_path

    assert_select "#today-minutes", text: "About 1 minute today"
  end

  test "Today greets a learner back after a break of four days or more, and no one else" do
    learner = users(:two)
    sign_in_as(learner)

    travel_to Time.zone.parse("2026-10-28 12:00") do
      get root_path
      assert_select "header p", text: "Good to see you again", count: 0
      assert_select "header p", text: "Welcome back", count: 0

      ListeningDay.add(learner, 60, on: Date.new(2026, 10, 27))
      get root_path
      assert_select "header p", text: "Good to see you again", count: 0

      learner.listening_days.delete_all
      ListeningDay.add(learner, 60, on: Date.new(2026, 10, 23))
      get root_path
      assert_select "header p", text: "Good to see you again"
    end
  end

  test "back after a break with a big backlog, Today asks for one review round" do
    learner = users(:two)
    sign_in_as(learner)
    QuizQuestion.sync_for(lessons(:one))
    questions = lessons(:one).quiz_questions.merge(QuizQuestion.still_answerable).to_a
    assert_operator questions.size, :>, 2

    travel_to Time.zone.parse("2026-10-28 12:00")
    ListeningDay.add(learner, 60, on: Date.new(2026, 10, 20))
    questions.each do |q|
      QuizReview.create!(user: learner, quiz_question: q, box: 2, fsrs_state: 2, stability: 1.0, difficulty: 5.0,
                         last_reviewed_at: 9.days.ago, due_at: 3.days.ago)
    end

    # The fixtures hold fewer cards than a real round, so the round is made smaller.
    stub_const(DailyPath, :REVIEW_ROUND_SIZE, 2) { get root_path }

    assert_select "a[href=?]", review_path, text: /#{questions.size} reviews waited for you\. One round today is plenty; the rest can wait\./
    assert_select "a[href=?]", review_path, text: /Review · one round/
  ensure
    travel_back
  end

  test "the time chosen is kept for the next visit, and Show everything forgets it" do
    sign_in_as(users(:two))
    patch daily_time_path, params: { minutes: 5 }

    assert_redirected_to root_path
    assert_equal 5, users(:two).reload.daily_minutes

    get root_path

    assert_select "button[aria-pressed=true]", text: "5 min"
    assert_select "a[href=?]", lesson_conversation_path(lessons(:one)), count: 0

    patch daily_time_path, params: { minutes: "all" }

    assert_redirected_to root_path
    assert_nil users(:two).reload.daily_minutes
    get root_path

    assert_select "button[aria-pressed=true]", count: 0
    assert_select "a[href=?]", lesson_conversation_path(lessons(:one))
  end

  test "a minutes link overrides the saved choice for that visit, without saving" do
    users(:two).update!(daily_minutes: 5)
    sign_in_as(users(:two))

    get root_path(minutes: 20)

    assert_select "button[aria-pressed=true]", text: "20 min"

    get root_path(minutes: "all")

    assert_select "button[aria-pressed=true]", count: 0
    assert_select "a[href=?]", lesson_conversation_path(lessons(:one))
    assert_equal 5, users(:two).reload.daily_minutes
  end

  test "an unknown minutes value is ignored" do
    sign_in_as(users(:two))
    [ "7", "0", "-5", "abc" ].each do |value|
      get root_path(minutes: value)

      assert_response :success
      assert_select "button[aria-pressed=true]", count: 0
    end
    get root_path(minutes: 7)

    assert_response :success
    assert_select "button[aria-pressed=true]", count: 0
    assert_select "a[href=?]", lesson_conversation_path(lessons(:one))
  end

  test "shows today's items and the learner's place" do
    sign_in_as(users(:two))
    get root_path

    assert_response :success
    assert_select "h1", "Your day"
    assert_select "a[href=?]", lesson_path(lessons(:one))
    assert_select "a[href=?]", lesson_chat_path(lessons(:one))
    assert_select "a[href=?]", lesson_conversation_path(lessons(:one))
    assert_match "Ballindine", response.body
    assert_match "East Mayo", response.body
    assert_select "a[href=?]", OnboardingsHelper::GAELTACHT_1926_URL
  end

  test "the tutor step rests on Today once the learner has answered the tutor today; the comhrá stays" do
    chat = users(:two).chat_sessions.create!(lesson: lessons(:one), kind: :tutor)
    chat.chat_messages.create!(role: "user", content: "an answer")
    sign_in_as(users(:two))

    get root_path

    assert_response :success
    assert_select "a[href=?]", lesson_chat_path(lessons(:one)), count: 0
    assert_select "a[href=?]", lesson_conversation_path(lessons(:one))
  end

  test "a turn just after midnight in Dublin rests the step for that Dublin day only" do
    chat = users(:two).chat_sessions.create!(lesson: lessons(:one), kind: :tutor)
    travel_to Time.utc(2026, 7, 1, 23, 30) do # 00:30 on 2 July in Dublin
      chat.chat_messages.create!(role: "user", content: "an answer")
      assert_not_includes DailyPath.new(users(:two)).items.map(&:path), lesson_chat_path(lessons(:one))
    end
    travel_to Time.utc(2026, 7, 2, 22, 30) do # 23:30 on 2 July in Dublin, still the same day (not by UTC)
      assert_not_includes DailyPath.new(users(:two)).items.map(&:path), lesson_chat_path(lessons(:one))
    end
    travel_to Time.utc(2026, 7, 2, 23, 30) do # 00:30 on 3 July in Dublin
      assert_includes DailyPath.new(users(:two)).items.map(&:path), lesson_chat_path(lessons(:one))
    end
  end

  test "shows where the learner has got to, and what is next" do
    users(:two).listening_times.create!(abairt_recording_id: 1, seconds: 6 * 60)
    sign_in_as(users(:two))
    get root_path

    assert_select "li", text: /Listened for 5 minutes to Mayo speakers.*next: 15 minutes/m
    assert_select "li", text: /Your first words come from a lesson's quiz/
    assert_select "li", text: /No spoken conversation yet/
  end

  test "shows the minutes the learner has spoken as a milestone, with the next step" do
    14.times { SpeakingDay.add(users(:two), 30) } # 7 minutes of recording yourself
    sign_in_as(users(:two))
    get root_path

    assert_select "li", text: /You've spoken Irish for 5 minutes, with the tutor or recording yourself.*next: 15 minutes/m do
      assert_select "a[href=?]", lessons_path, text: "next: 15 minutes"
    end
  end

  test "shows the whole phrases the learner knows from review, linking to the review" do
    5.times { |i| lessons(:one).phrases.create!(irish: "frása #{i}", english: "phrase #{i}") }
    QuizQuestion.sync_for(lessons(:one))
    QuizQuestion.where(source_type: "Phrase").each do |question|
      QuizReview.create!(user: users(:two), quiz_question: question, fsrs_state: QuizReview::REVIEW_STATE,
                         stability: QuizReview::KNOWN_STABILITY, due_at: 1.day.from_now)
    end
    sign_in_as(users(:two))
    get root_path

    assert_select "li", text: /You know 5 whole phrases from your review, both ways round.*next: 10/m do
      assert_select "a[href=?]", review_path, text: "next: 10"
    end
  end

  test "a learner with phrases in the course but none known sees where phrases start" do
    lessons(:one).phrases.create!(irish: "Slán abhaile", english: "Safe home")
    QuizQuestion.sync_for(lessons(:one))
    sign_in_as(users(:two))
    get root_path

    assert_select "li", text: /Short phrases from the lessons come back in your review/
  end

  test "a learner who hasn't spoken yet sees where speaking time starts" do
    sign_in_as(users(:two))
    get root_path

    assert_select "li", text: /Minutes you speak, to the tutor or recording yourself, count here/
  end

  test "shows the phrases from Mayo speakers the learner made out, and links to their listening" do
    5.times do |i|
      clip = ListeningClip.create!(vocabulary_item: vocabulary_items(:dog), abairt_entry_id: 200 + i, irish: "one madra two",
                                   english: "a phrase", audio_url: "https://clips.test/#{i}", word_count: 3)
      users(:two).listens.create!(listening_clip: clip, understood: true)
    end
    sign_in_as(users(:two))
    get root_path

    assert_select "li", text: /You made out 5 phrases from Mayo speakers.*next: 10/m do
      assert_select "a[href=?]", listens_path
    end
  end

  test "shows the whole conversations the learner followed, and links to their listening" do
    ListeningClip.create!(vocabulary_item: vocabulary_items(:dog), abairt_entry_id: 250, irish: "one madra two", english: "a phrase",
                          audio_url: "https://clips.test/250", word_count: 3, abairt_recording_id: 15)
    sign_in_as(users(:two))

    get root_path
    assert_select "li", text: /Conversations you say you followed count here.*next: 1/m

    users(:two).listening_times.create!(abairt_recording_id: 15, seconds: 300, followed: true)
    get root_path

    assert_select "li", text: /You followed a whole conversation from Mayo speakers.*next: 3/m do
      assert_select "a[href=?]", listens_path
    end
  end

  test "Today says what the learner can do, once a first step is reached, and not before" do
    ListeningClip.create!(vocabulary_item: vocabulary_items(:dog), abairt_entry_id: 251, irish: "one madra two", english: "a phrase",
                          audio_url: "https://clips.test/251", word_count: 3, abairt_recording_id: 15)
    sign_in_as(users(:two))

    get root_path
    assert_select "#can-do-heading", count: 0

    users(:two).listening_times.create!(abairt_recording_id: 15, seconds: 300, followed: true)
    get root_path

    assert_select "#can-do-heading", text: "What you can do"
    assert_select "section[aria-labelledby=can-do-heading] li", count: 1 do
      assert_select "span", text: "Listening"
      assert_select "span", text: "You can follow a whole conversation from Mayo speakers, by your own word"
      assert_select "a[href=?]", listens_path, text: /See each one on Your listening/
    end
  end

  test "the speaking can-do line links to Your speaking" do
    chat = users(:two).chat_sessions.create!(lesson: lessons(:one), kind: :conversation)
    4.times { chat.chat_messages.create!(role: "user", content: "a", spoken_seconds: 30) }
    sign_in_as(users(:two))

    get root_path

    assert_select "section[aria-labelledby=can-do-heading] li", count: 1 do
      assert_select "span", text: "Speaking"
      assert_select "a[href=?]", speaking_path, text: /See each one on Your speaking/
    end
  end

  test "shows minutes listened this week" do
    ListeningDay.add(users(:two), 150)
    sign_in_as(users(:two))
    get root_path

    assert_select "p", text: /minutes listened.*3 this week/m
  end

  test "each next step links to where the learner can reach it" do
    sign_in_as(users(:two))
    get root_path

    assert_select "li a[href=?]", review_path, text: /next: 10/
    assert_select "li a[href=?]", listens_path, text: /next: 5 minutes/
    assert_select "li a[href=?]", lessons_path, text: /in one go/
    assert_select "li a[href=?]", lessons_path, text: "next: 1 lesson"
    assert_select "li a[href=?]", listens_path, text: "next: 5", count: 1
  end

  test "shows the review forecast once reviews are scheduled" do
    sign_in_as(users(:two))
    get root_path
    assert_select "p", text: /Tomorrow:/, count: 0

    QuizQuestion.sync_for(lessons(:one))
    QuizReview.create!(user: users(:two), quiz_question: QuizQuestion.first, box: 2, due_at: Time.current.tomorrow.noon)
    get root_path
    assert_select "p", text: /Tomorrow: 1/

    QuizReview.update_all(due_at: 4.days.from_now.noon)
    get root_path
    assert_select "p", text: /Tomorrow: 0 · This week: 1/

    QuizReview.update_all(due_at: 30.days.from_now)
    get root_path
    assert_select "p", text: /Tomorrow:/, count: 0
  end

  test "shows an empty state when there is nothing to do" do
    Lesson.update_all(published: false)
    sign_in_as(users(:two))
    get root_path

    assert_response :success
    assert_match "Nothing is due today", response.body
  end

  test "shows the minutes the learner has spoken" do
    user = users(:two)
    chat = user.chat_sessions.create!(lesson: lessons(:one), kind: :conversation)
    4.times { chat.chat_messages.create!(role: "user", content: "spoken", spoken_seconds: 30) }
    sign_in_as(user)

    get root_path

    assert_match "minutes spoken", response.body
    assert_match "2 this week", response.body
  end

  test "minutes spoken on Today include recording yourself, with no conversation" do
    user = users(:two)
    4.times { SpeakingDay.add(user, 30) }
    sign_in_as(user)

    get root_path

    assert_match "minutes spoken", response.body
    assert_match "2 this week", response.body
  end

  test "every navigation landmark has its own label" do
    sign_in_as(users(:two))
    get root_path

    labels = css_select("nav").map { |n| n["aria-label"] }
    assert labels.size >= 2
    assert_equal labels.compact.uniq.size, labels.size, "navs need distinct labels: #{labels.inspect}"
  end

  test "shows the exercises the learner knows, and links to the review" do
    exercise = exercises(:one)
    exercise.update!(answer: "Dia dhuit")
    QuizQuestion.sync_for(lessons(:one))
    QuizReview.create!(user: users(:two), quiz_question: QuizQuestion.find_by!(source: exercise),
                       fsrs_state: QuizReview::REVIEW_STATE, stability: 10.0, due_at: 1.week.from_now)
    sign_in_as(users(:two))

    get root_path
    assert_select "li", text: /You know 1 exercise from your review, by your own rating.*next: 3/m do
      assert_select "a[href=?]", review_path
    end
  end
end
