require "test_helper"

class ReviewsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:two)
    @lesson = lessons(:one)
    QuizQuestion.sync_for(@lesson)
  end

  test "requires sign in" do
    get review_path
    assert_redirected_to new_session_path
  end

  test "draws the most overdue words and no more than the round size" do
    sign_in_as(@user)
    questions = @lesson.quiz_questions.order(:id).to_a
    older, newer = questions.first, questions.second
    QuizReview.create!(user: @user, quiz_question: newer, box: 2, fsrs_state: 2, stability: 1.0, difficulty: 5.0, due_at: 1.hour.ago)
    QuizReview.create!(user: @user, quiz_question: older, box: 2, fsrs_state: 2, stability: 1.0, difficulty: 5.0, due_at: 2.days.ago)

    get review_path
    assert_response :success
    assert_match(/value="#{older.id}"/, response.body)
    assert_operator session[ReviewsController::ROUND_KEY]["ids"].size, :<=, ReviewsController::ROUND_SIZE
  end

  test "the due words most likely forgotten come first, not only the most overdue" do
    sign_in_as(@user)
    fresh, fading = @lesson.quiz_questions.order(:id).first(2)
    # Due longer ago, but reviewed recently against a long memory: still likely remembered.
    QuizReview.create!(user: @user, quiz_question: fresh, box: 3, fsrs_state: 2, stability: 30.0, difficulty: 5.0,
                       last_reviewed_at: 10.days.ago, due_at: 3.days.ago)
    # Due more recently, but a short memory, long since reviewed: most likely forgotten.
    QuizReview.create!(user: @user, quiz_question: fading, box: 2, fsrs_state: 2, stability: 2.0, difficulty: 5.0,
                       last_reviewed_at: 8.days.ago, due_at: 1.day.ago)

    get review_path

    assert_equal [ fading.id, fresh.id ], session[ReviewsController::ROUND_KEY]["ids"].first(2)
  end

  test "words from other lessons are included" do
    sign_in_as(@user)
    other = Lesson.create!(number: 99, title: "Other", lesson_type: "curriculum")
    other.vocabulary_items.create!(irish: "bó", english: "cow")
    QuizQuestion.sync_for(other)
    question = other.quiz_questions.first
    QuizReview.create!(user: @user, quiz_question: question, box: 2, fsrs_state: 2, stability: 1.0, difficulty: 5.0, due_at: 1.day.ago)

    get review_path
    assert_includes session[ReviewsController::ROUND_KEY]["ids"], question.id
  end

  test "new words are added only up to the cap" do
    sign_in_as(@user)
    get review_path
    assert_operator session[ReviewsController::ROUND_KEY]["ids"].size, :<=, ReviewsController::NEW_WORDS
  end

  test "answering schedules the word and a finished round shows the forecast" do
    sign_in_as(@user)
    get review_path
    id = session[ReviewsController::ROUND_KEY]["ids"].first
    question = QuizQuestion.find(id)

    assert_difference -> { ReviewLog.count }, 1 do
      post answer_review_path, params: { question_id: id, choice: question.answer }
    end
    assert_response :success
    assert QuizReview.find_by(user: @user, quiz_question: question).due_at.present?

    session_round = session[ReviewsController::ROUND_KEY]
    (session_round["ids"].size - 1).times do
      get review_path
      q = QuizQuestion.find(session[ReviewsController::ROUND_KEY]["ids"][session[ReviewsController::ROUND_KEY]["pos"]])
      post answer_review_path, params: { question_id: q.id, choice: q.answer }
    end
    get review_path
    assert_match(/Round complete/, response.body)
    assert_match(/Tomorrow: \d+ · This week: \d+/, response.body)
  end

  test "the round summary points to the next step on the daily path" do
    sign_in_as(@user)
    get review_path
    ids = session[ReviewsController::ROUND_KEY]["ids"]
    ids.size.times do
      get review_path
      q = QuizQuestion.find(session[ReviewsController::ROUND_KEY]["ids"][session[ReviewsController::ROUND_KEY]["pos"]])
      post answer_review_path, params: { question_id: q.id, choice: q.answer }
    end
    next_step = DailyPath.new(@user).next_step_after_review
    get review_path
    assert_match(/Round complete/, response.body)
    assert_not_nil next_step
    assert_select "a[href=?]", next_step.path, text: /Up next/
  end

  test "the round summary lists the words answered wrongly" do
    sign_in_as(@user)
    get review_path
    ids = session[ReviewsController::ROUND_KEY]["ids"]
    wrong = QuizQuestion.find(ids.first)
    post answer_review_path, params: { question_id: wrong.id, choice: "definitely not it" }
    (ids.size - 1).times do
      get review_path
      q = QuizQuestion.find(session[ReviewsController::ROUND_KEY]["ids"][session[ReviewsController::ROUND_KEY]["pos"]])
      post answer_review_path, params: { question_id: q.id, choice: q.answer }
    end
    get review_path
    assert_match(/To look at again/, response.body)
    assert_includes response.body, ERB::Util.h(wrong.source.irish)
    assert_select "a[href=?]", lesson_path(wrong.lesson)
  end

  test "a missed word from an unpublished lesson shows no lesson link to a learner" do
    sign_in_as(@user)
    get review_path
    ids = session[ReviewsController::ROUND_KEY]["ids"]
    wrong = QuizQuestion.find(ids.first)
    post answer_review_path, params: { question_id: wrong.id, choice: "definitely not it" }
    (ids.size - 1).times do
      get review_path
      q = QuizQuestion.find(session[ReviewsController::ROUND_KEY]["ids"][session[ReviewsController::ROUND_KEY]["pos"]])
      post answer_review_path, params: { question_id: q.id, choice: q.answer }
    end
    wrong.lesson.update_columns(published: false)
    get review_path
    assert_select "a[href=?]", lesson_path(wrong.lesson), count: 0
  end

  test "a perfect round lists nothing to look at again" do
    sign_in_as(@user)
    get review_path
    ids = session[ReviewsController::ROUND_KEY]["ids"]
    ids.size.times do
      get review_path
      q = QuizQuestion.find(session[ReviewsController::ROUND_KEY]["ids"][session[ReviewsController::ROUND_KEY]["pos"]])
      post answer_review_path, params: { question_id: q.id, choice: q.answer }
    end
    get review_path
    assert_no_match(/To look at again/, response.body)
  end

  test "nothing due and no new words shows the caught-up state" do
    sign_in_as(users(:admin))
    get review_path
    assert_response :success
  end

  test "reset clears the round" do
    sign_in_as(@user)
    get review_path
    delete reset_review_path
    assert_redirected_to root_path
    assert_nil session[ReviewsController::ROUND_KEY]
  end

  test "answering a question outside the round redirects without recording" do
    sign_in_as(@user)
    get review_path
    ids = session[ReviewsController::ROUND_KEY]["ids"]
    outsider = @lesson.quiz_questions.where.not(id: ids).first
    skip "no spare question" unless outsider
    assert_no_difference -> { ReviewLog.count } do
      post answer_review_path, params: { question_id: outsider.id, choice: outsider.answer }
    end
    assert_redirected_to review_path
  end

  test "a word answered elsewhere since the round began is skipped" do
    sign_in_as(@user)
    get review_path
    id = session[ReviewsController::ROUND_KEY]["ids"].first
    QuizReview.create!(user: @user, quiz_question_id: id, box: 2, fsrs_state: 2, stability: 1.0,
                       difficulty: 5.0, last_reviewed_at: Time.current, due_at: 1.day.from_now)
    get review_path
    assert_equal 1, session[ReviewsController::ROUND_KEY]["pos"]
  end

  def due_review(question, times_correct:)
    QuizReview.create!(user: @user, quiz_question: question, box: 2, fsrs_state: 2, stability: 1.0,
                       difficulty: 5.0, times_correct: times_correct, last_reviewed_at: 2.days.ago, due_at: 1.hour.ago)
  end

  test "a new word is multiple choice" do
    sign_in_as(@user)
    get review_path
    assert_select "button[name=choice]"
    assert_select "button[name=rating]", false
  end

  test "a word answered right before becomes a Say it card, in English to Irish" do
    sign_in_as(@user)
    question = @lesson.quiz_questions.find_by(direction: "en_ga")
    due_review(question, times_correct: 1)
    QuizReview.where(user: @user).where.not(quiz_question: question).delete_all

    get review_path
    assert_response :success
    assert session[ReviewsController::ROUND_KEY]["ids"].first == question.id
    assert_select "button[name=choice]", false
    assert_select "button[name=rating]", 4
    assert_select "[data-controller=reveal]"
  end

  test "Say it with Mayo audio hides the Irish until shown" do
    sign_in_as(@user)
    question = @lesson.quiz_questions.find_by(direction: "ga_en")
    question.source.update!(audio_url: "https://example.com/a.mp3")
    due_review(question, times_correct: 2)
    get review_path
    assert session[ReviewsController::ROUND_KEY]["ids"].first == question.id
    assert_select "[data-testid=say-it-audio] audio[src='https://example.com/a.mp3'][data-saved-speed]"
    assert_select "p[hidden]", text: question.prompt
  end

  test "Say it with Mayo audio offers record yourself inside the revealed answer" do
    sign_in_as(@user)
    question = @lesson.quiz_questions.find_by(direction: "en_ga")
    question.source.update!(audio_url: "https://example.com/a.mp3")
    due_review(question, times_correct: 1)
    QuizReview.where(user: @user).where.not(quiz_question: question).delete_all
    get review_path
    assert_equal question.id, session[ReviewsController::ROUND_KEY]["ids"].first
    assert_select "[data-reveal-target=hidden] [data-testid=record-yourself-note]", text: I18n.t("shared.record_yourself.note")
    assert_select "[data-reveal-target=hidden] [data-testid=say-it-recorder][data-recorder-report-url-value=?]", speaking_time_path
    assert_select "[data-reveal-target=hidden] [data-testid=say-it-recorder][data-controller=recorder]" do
      assert_select "button[data-action='recorder#toggle'][aria-label=?]", I18n.t("shared.record_yourself.record")
      assert_select "button[data-action='recorder#play'][disabled]"
    end
  end

  test "Say it with an Irish audio prompt offers record yourself after Show" do
    sign_in_as(@user)
    question = @lesson.quiz_questions.find_by(direction: "ga_en")
    question.source.update!(audio_url: "https://example.com/a.mp3")
    due_review(question, times_correct: 2)
    get review_path
    assert_equal question.id, session[ReviewsController::ROUND_KEY]["ids"].first
    assert_select "[data-testid=say-it-audio] audio"
    assert_select "[data-reveal-target=hidden] [data-testid=say-it-recorder][role=group][aria-labelledby=say-it-compare]"
    assert_select "#say-it-compare", text: I18n.t("reviews.show.compare")
  end

  test "Say it without any audio has no record yourself" do
    sign_in_as(@user)
    question = @lesson.quiz_questions.find_by(direction: "en_ga")
    question.source.update!(audio_url: nil)
    question.source.audio.purge if question.source.audio.attached?
    due_review(question, times_correct: 1)
    QuizReview.where(user: @user).where.not(quiz_question: question).delete_all
    with_abair_key(nil) { get review_path }
    assert_select "[data-testid=say-it-recorder]", false
  end

  test "multiple choice cards have no record yourself" do
    sign_in_as(@user)
    question = @lesson.quiz_questions.find_by(direction: "ga_en")
    question.source.update!(audio_url: "https://example.com/a.mp3")
    QuizReview.where(user: @user).delete_all
    due_review(question, times_correct: 0)
    get review_path
    assert_select "[data-testid=say-it-recorder]", false
  end

  test "multiple choice Irish prompts have the Mayo audio" do
    sign_in_as(@user)
    question = @lesson.quiz_questions.find_by(direction: "ga_en")
    question.source.update!(audio_url: "https://example.com/a.mp3")
    QuizReview.where(user: @user).delete_all
    due_review(question, times_correct: 0)
    get review_path
    assert session[ReviewsController::ROUND_KEY]["ids"].first == question.id
    assert_select "audio[src='https://example.com/a.mp3']"
  end

  test "a self-rating schedules the word and Again counts as wrong" do
    sign_in_as(@user)
    question = @lesson.quiz_questions.first
    due_review(question, times_correct: 1)
    QuizReview.where(user: @user).where.not(quiz_question: question).delete_all
    get review_path

    assert_difference -> { ReviewLog.count }, 1 do
      post answer_review_path, params: { question_id: question.id, rating: "again" }
    end
    assert_response :success
    assert_equal 1, QuizReview.find_by(user: @user, quiz_question: question).times_wrong
    assert_select ".line-through", false
  end

  test "Easy is scheduled further out than Good" do
    sign_in_as(@user)
    due = {}
    %w[good easy].each do |rating|
      QuizReview.where(user: @user).delete_all
      session_reset
      question = @lesson.quiz_questions.first
      due_review(question, times_correct: 1)
      get review_path
      id = session[ReviewsController::ROUND_KEY]["ids"].first
      post answer_review_path, params: { question_id: id, rating: rating }
      due[rating] = QuizReview.find_by(user: @user, quiz_question_id: id).due_at
    end
    assert_operator due["easy"], :>, due["good"]
  end

  test "a rating is ignored for a word that is still multiple choice" do
    sign_in_as(@user)
    get review_path
    id = session[ReviewsController::ROUND_KEY]["ids"].first
    post answer_review_path, params: { question_id: id, rating: "easy", choice: "wrong" }
    assert_equal 1, QuizReview.find_by(user: @user, quiz_question_id: id).times_wrong
  end

  test "Hard counts as remembered" do
    sign_in_as(@user)
    question = @lesson.quiz_questions.first
    due_review(question, times_correct: 1)
    QuizReview.where(user: @user).where.not(quiz_question: question).delete_all
    get review_path
    post answer_review_path, params: { question_id: session[ReviewsController::ROUND_KEY]["ids"].first, rating: "hard" }
    assert_response :success
    assert_equal 2, QuizReview.find_by(user: @user, quiz_question: question).times_correct
  end

  test "the empty page lists words missed three times lately" do
    sign_in_as(@user)
    question = @lesson.quiz_questions.find_by(source_type: "VocabularyItem")
    3.times { log_answer(question, correct: false) }
    @lesson.quiz_questions.each do |q|
      QuizReview.create!(user: @user, quiz_question: q, box: 2, fsrs_state: 2, stability: 1.0, difficulty: 5.0, due_at: 3.days.from_now)
    end
    get review_path
    assert_select "#tricky-heading", text: "Words to watch"
    assert_match question.source.irish, response.body
  end

  test "words missed fewer than three times, or long ago, are not listed" do
    sign_in_as(@user)
    question = @lesson.quiz_questions.find_by(source_type: "VocabularyItem")
    2.times { log_answer(question, correct: false) }
    3.times { log_answer(question, correct: false, at: 45.days.ago) }
    log_answer(question, correct: true)
    assert_empty ReviewLog.tricky_words_for(@user)
  end

  test "a multiple-choice card holds an answer given with no signal" do
    sign_in_as(@user)
    get review_path

    assert_select "button[name=choice]"
    assert_answers_held_offline
  end

  test "a Say it card's ratings hold an answer given with no signal" do
    sign_in_as(@user)
    question = @lesson.quiz_questions.find_by(direction: "en_ga")
    due_review(question, times_correct: 1)
    QuizReview.where(user: @user).where.not(quiz_question: question).delete_all
    get review_path

    assert_select "button[name=rating]", 4
    assert_answers_held_offline
  end

  test "a gender card holds an answer given with no signal" do
    sign_in_as(@user)
    dog = vocabulary_items(:dog)
    dog.update!(part_of_speech: "noun")
    know_meaning(dog)
    gender = QuizQuestion.find_by!(source: dog, direction: "gender")
    QuizReview.create!(user: @user, quiz_question: gender, box: 2, fsrs_state: 2, stability: 1.0, difficulty: 5.0,
                       times_correct: 2, due_at: 1.year.ago, last_reviewed_at: 3.days.ago)
    get review_path

    assert_select "[data-testid=gender-card]"
    assert_answers_held_offline
  end

  # A held answer is sent once the phone is back online; if it reaches the
  # server twice (a second tap while the first is in flight), only one counts.
  test "the same answer posted twice is recorded once" do
    sign_in_as(@user)
    get review_path
    question = QuizQuestion.find(session[ReviewsController::ROUND_KEY]["ids"].first)

    assert_difference -> { ReviewLog.count }, 1 do
      2.times { post answer_review_path, params: { question_id: question.id, choice: question.answer } }
    end
    assert_redirected_to review_path
  end

  private

  def log_answer(question, correct:, at: Time.current)
    ReviewLog.create!(user: @user, quiz_question: question, prompt: question.prompt, correct: correct,
                      answered_at: at, box_before: 1, box_after: 1)
  end

  # Answers tapped with no signal are held on the card and sent when it's back
  # (held_answer_controller.js), on every kind of card that posts an answer. The
  # status line is always in the page, empty, so screen readers announce it.
  def assert_answers_held_offline(count: 1)
    assert_select "form[data-controller=held-answer][data-action='submit->held-answer#hold']" \
                  "[data-held-answer-held-text-value=?][data-held-answer-sending-text-value=?]",
                  I18n.t("reviews.held_answer"), I18n.t("reviews.sending_answer"), count: count
    assert_select "form[data-controller=held-answer] p[role=status][data-held-answer-target=status]:not([hidden])",
                  count: count, text: ""
    assert_select "form[data-controller=held-answer] button[type=submit][class*='aria-pressed:border-ink']"
  end

  test "the answer shows a noun's gender, genitive and plural" do
    sign_in_as(@user)
    question = @lesson.quiz_questions.find_by(direction: "ga_en")
    question.source.update!(gender: "f", genitive: "na fuinneoige", plural: "fuinneogaí", plural_source_entry_id: 7)
    QuizReview.where(user: @user).delete_all
    due_review(question, times_correct: 0)
    get review_path
    assert_equal question.id, session[ReviewsController::ROUND_KEY]["ids"].first

    post answer_review_path, params: { question_id: question.id, choice: question.answer }
    assert_select "[data-test=noun-forms]" do
      assert_select "span", text: "Feminine"
      assert_select "span[lang=ga]", text: "na fuinneoige"
      assert_select "span[lang=ga]", text: "fuinneogaí"
      assert_select ".chip", count: 1, text: "Abairt"
    end
  end

  test "the answer shows no forms line for a word with none" do
    sign_in_as(@user)
    question = @lesson.quiz_questions.find_by(direction: "ga_en")
    question.source.update!(gender: nil, genitive: nil, plural: nil)
    QuizReview.where(user: @user).delete_all
    due_review(question, times_correct: 0)
    get review_path

    post answer_review_path, params: { question_id: question.id, choice: "wrong" }
    assert_response :success
    assert_select "[data-test=noun-forms]", false
  end

  test "a masculine noun shows Masculine, on a Say it answer too" do
    sign_in_as(@user)
    question = @lesson.quiz_questions.find_by(direction: "en_ga")
    question.source.update!(gender: "m", genitive: "an mhadra", genitive_source_entry_id: 3, plural: nil)
    QuizReview.where(user: @user).delete_all
    due_review(question, times_correct: 1)
    get review_path
    assert_equal question.id, session[ReviewsController::ROUND_KEY]["ids"].first

    post answer_review_path, params: { question_id: question.id, rating: "good" }
    assert_select "[data-test=noun-forms]" do
      assert_select "span", text: "Masculine"
      assert_select "span[lang=ga]", text: "an mhadra"
      assert_select ".chip", count: 1, text: "Abairt"
    end
  end

  test "a phrase answer shows no forms line" do
    sign_in_as(@user)
    phrase = @lesson.phrases.create!(irish: "Dia dhuit", english: "hello")
    QuizQuestion.sync_for(@lesson)
    question = QuizQuestion.find_by!(source: phrase, direction: "ga_en")
    QuizReview.where(user: @user).delete_all
    due_review(question, times_correct: 0)
    get review_path
    assert_equal question.id, session[ReviewsController::ROUND_KEY]["ids"].first

    post answer_review_path, params: { question_id: question.id, choice: question.answer }
    assert_response :success
    assert_select "[data-test=noun-forms]", false
  end

  test "the answer links back to the lesson's word list" do
    sign_in_as(@user)
    get review_path
    question = QuizQuestion.find(session[ReviewsController::ROUND_KEY]["ids"].first)
    post answer_review_path, params: { question_id: question.id, choice: "definitely not it" }
    assert_select "[data-test=from-lesson] a[href=?]", lesson_path(question.lesson, anchor: "vocabulary"),
                  text: "From #{question.lesson.display_title}"
  end

  test "a phrase from a grammar rule links to the rule, by name" do
    sign_in_as(@user)
    rule = grammar_rules(:one)
    phrase = @lesson.phrases.create!(irish: "Dia dhuit", english: "hello", source: rule)
    QuizQuestion.sync_for(@lesson)
    question = QuizQuestion.find_by!(source: phrase, direction: "ga_en")
    QuizReview.where(user: @user).delete_all
    due_review(question, times_correct: 0)
    get review_path
    assert_equal question.id, session[ReviewsController::ROUND_KEY]["ids"].first

    post answer_review_path, params: { question_id: question.id, choice: question.answer }
    assert_select "[data-test=from-lesson] a[href=?]", lesson_path(@lesson, anchor: "grammar-rule-#{rule.id}"),
                  text: "From #{@lesson.display_title} · grammar: #{rule.title}"
  end

  test "a phrase from a grammar section links to its rule, by name" do
    sign_in_as(@user)
    section = grammar_sections(:one)
    phrase = @lesson.phrases.create!(irish: "Dia dhuit", english: "hello", source: section)
    QuizQuestion.sync_for(@lesson)
    question = QuizQuestion.find_by!(source: phrase, direction: "ga_en")
    QuizReview.where(user: @user).delete_all
    due_review(question, times_correct: 0)
    get review_path

    post answer_review_path, params: { question_id: question.id, choice: question.answer }
    rule = section.grammar_rule
    assert_select "[data-test=from-lesson] a[href=?]", lesson_path(@lesson, anchor: "grammar-rule-#{rule.id}"),
                  text: "From #{@lesson.display_title} · grammar: #{rule.title}"
  end

  test "a phrase not from a grammar rule links to the lesson itself" do
    sign_in_as(@user)
    phrase = @lesson.phrases.create!(irish: "Dia dhuit", english: "hello")
    QuizQuestion.sync_for(@lesson)
    question = QuizQuestion.find_by!(source: phrase, direction: "ga_en")
    QuizReview.where(user: @user).delete_all
    due_review(question, times_correct: 0)
    get review_path

    post answer_review_path, params: { question_id: question.id, choice: question.answer }
    assert_select "[data-test=from-lesson] a[href=?]", lesson_path(@lesson)
  end

  test "an exercise answer links to the lesson's exercises" do
    sign_in_as(@user)
    exercise = exercises(:one)
    exercise.update!(answer: "Dia dhuit")
    question = QuizQuestion.sync_exercises([ exercise.id ]).then { QuizQuestion.find_by!(source: exercise) }
    QuizReview.where(user: @user).delete_all
    due_review(question, times_correct: 1)
    get review_path
    assert_equal question.id, session[ReviewsController::ROUND_KEY]["ids"].first

    post answer_review_path, params: { question_id: question.id, rating: "good" }
    assert_select "[data-test=from-lesson] a[href=?]", lesson_path(exercise.lesson, anchor: "exercises")
  end

  test "an answer from a lesson no longer published shows no link to a learner" do
    sign_in_as(@user)
    get review_path
    question = QuizQuestion.find(session[ReviewsController::ROUND_KEY]["ids"].first)
    question.lesson.update_columns(published: false)
    post answer_review_path, params: { question_id: question.id, choice: question.answer }
    assert_response :success
    assert_select "[data-test=from-lesson]", false
  end

  test "an admin still gets the link on a lesson that isn't published" do
    admin = users(:admin)
    sign_in_as(admin)
    get review_path
    question = QuizQuestion.find(session[ReviewsController::ROUND_KEY]["ids"].first)
    question.lesson.update_columns(published: false)
    post answer_review_path, params: { question_id: question.id, choice: question.answer }
    assert_select "[data-test=from-lesson] a[href=?]", lesson_path(question.lesson, anchor: "vocabulary")
  end

  def session_reset
    delete reset_review_path
  end

  test "an answered exercise joins the round as a self-rated card" do
    sign_in_as(@user)
    exercise = exercises(:one)
    exercise.update!(answer: "Dia dhuit")
    get review_path
    question = QuizQuestion.find_by!(source: exercise)
    assert_includes session[ReviewsController::ROUND_KEY]["ids"], question.id
    assert_operator session[ReviewsController::ROUND_KEY]["ids"].size, :<=, ReviewsController::NEW_WORDS

    session[ReviewsController::ROUND_KEY]["ids"].index(question.id).times do
      q = QuizQuestion.find(session[ReviewsController::ROUND_KEY]["ids"][session[ReviewsController::ROUND_KEY]["pos"]])
      post answer_review_path, params: { question_id: q.id, choice: q.answer }
      get review_path
    end
    assert_select "[data-testid=exercise-card]"
    assert_match "What is the Irish for hello?", response.body
    assert_select "[lang=ga]", text: "Dia dhuit"
    assert_select "button[name=rating][value=good]"
    assert_select "button[name=choice]", count: 0

    assert_difference -> { ReviewLog.count }, 1 do
      post answer_review_path, params: { question_id: question.id, rating: "hard" }
    end
    review = QuizReview.find_by!(user: @user, quiz_question: question)
    assert_equal 1, review.times_correct
    assert review.due_at.future?
  end

  test "an exercise rated Again is listed to look at again" do
    sign_in_as(@user)
    exercise = exercises(:one)
    exercise.update!(answer: "Dia dhuit")
    QuizQuestion.sync_for(@lesson)
    question = QuizQuestion.find_by!(source: exercise)
    QuizReview.create!(user: @user, quiz_question: question, box: 2, fsrs_state: 2, stability: 1.0, difficulty: 5.0, due_at: 1.hour.ago)
    @lesson.quiz_questions.where.not(id: question.id).find_each do |q|
      QuizReview.create!(user: @user, quiz_question: q, box: 2, fsrs_state: 2, stability: 30.0, difficulty: 5.0, due_at: 1.week.from_now)
    end

    get review_path
    assert_equal [ question.id ], session[ReviewsController::ROUND_KEY]["ids"]
    post answer_review_path, params: { question_id: question.id, rating: "again" }
    get review_path
    assert_match(/Round complete/, response.body)
    assert_select "[lang=ga]", text: "Dia dhuit"
  end

  test "an exercise whose answer was removed is left out" do
    sign_in_as(@user)
    exercise = exercises(:one)
    exercise.update!(answer: "Dia dhuit")
    QuizQuestion.sync_for(@lesson)
    question = QuizQuestion.find_by!(source: exercise)
    QuizReview.create!(user: @user, quiz_question: question, box: 2, fsrs_state: 2, stability: 1.0, difficulty: 5.0, due_at: 1.hour.ago)
    exercise.update!(answer: "")

    get review_path
    ids = session[ReviewsController::ROUND_KEY]&.dig("ids") || []
    assert_not_includes ids, question.id
    assert QuizReview.exists?(user: @user, quiz_question: question), "the learner's review is kept"
  end

  test "no more than one new exercise joins a round" do
    sign_in_as(@user)
    exercises(:one).update!(answer: "Dia dhuit")
    2.times { |i| @lesson.exercises.create!(number: 10 + i, prompt: "Prompt #{i}", answer: "Freagra #{i}", position: 10 + i) }
    get review_path
    ids = session[ReviewsController::ROUND_KEY]["ids"]
    assert_equal ReviewsController::NEW_EXERCISES, QuizQuestion.where(id: ids).exercise_cards.count
    assert_operator ids.size, :<=, ReviewsController::NEW_WORDS
  end

  test "an exercise answered in a lesson the learner already finished still reaches them" do
    sign_in_as(@user)
    finished = Lesson.create!(number: 98, title: "Finished", lesson_type: "curriculum", position: 0, published: true)
    finished.vocabulary_items.create!(irish: "bó", english: "cow")
    QuizQuestion.sync_for(finished)
    finished.quiz_questions.each do |q|
      QuizReview.create!(user: @user, quiz_question: q, box: 2, fsrs_state: 2, stability: 30.0, difficulty: 5.0, due_at: 1.month.from_now)
    end
    exercise = finished.exercises.create!(number: 1, prompt: "The cow is here.", answer: "Freagra", position: 1)
    assert_not_equal finished, DailyPath.new(@user).current_lesson

    get review_path
    assert_includes session[ReviewsController::ROUND_KEY]["ids"], QuizQuestion.find_by!(source: exercise).id
  end

  test "an exercise whose answer is removed during the round is skipped" do
    sign_in_as(@user)
    exercise = exercises(:one)
    exercise.update!(answer: "Dia dhuit")
    QuizQuestion.sync_for(@lesson)
    question = QuizQuestion.find_by!(source: exercise)
    QuizReview.create!(user: @user, quiz_question: question, box: 2, fsrs_state: 2, stability: 1.0, difficulty: 5.0, due_at: 1.hour.ago)
    get review_path
    assert_equal question.id, session[ReviewsController::ROUND_KEY]["ids"].first

    exercise.update!(answer: "")
    get review_path
    assert_redirected_to review_path
    assert_equal 1, session[ReviewsController::ROUND_KEY]["pos"]
  end

  def know_meaning(item)
    QuizQuestion.meaning_cards.where(source: item).find_each do |q|
      QuizReview.create!(user: @user, quiz_question: q, box: 2, fsrs_state: 2, stability: 30.0, difficulty: 5.0,
                         times_correct: 1, due_at: 1.month.from_now, last_reviewed_at: 1.day.ago)
    end
  end

  test "a noun's plural joins the round once the learner has got its meaning right" do
    sign_in_as(@user)
    dog = vocabulary_items(:dog)
    dog.update!(plural: "madraí", gender: nil)
    know_meaning(dog)

    get review_path
    plural = QuizQuestion.find_by!(source: dog, direction: "plural")
    ids = session[ReviewsController::ROUND_KEY]["ids"]
    assert_includes ids, plural.id
    assert_operator ids.size, :<=, ReviewsController::NEW_WORDS

    ids.index(plural.id).times do
      q = QuizQuestion.find(session[ReviewsController::ROUND_KEY]["ids"][session[ReviewsController::ROUND_KEY]["pos"]])
      post answer_review_path, params: { question_id: q.id, choice: q.answer }
      get review_path
    end
    assert_select "[data-testid=noun-form-card]"
    assert_match "Plural", response.body
    assert_select "[lang=ga]", text: "madra"
    assert_select "[lang=ga]", text: "madraí"
    assert_select "button[name=rating][value=good]"
    assert_select "button[name=choice]", count: 0

    post answer_review_path, params: { question_id: plural.id, rating: "again" }
    assert_response :success
    assert_match "The plural of", response.body
    assert_equal 1, QuizReview.find_by!(user: @user, quiz_question: plural).times_wrong
  end

  test "a noun's forms don't join the round before the learner knows its meaning" do
    sign_in_as(@user)
    vocabulary_items(:dog).update!(plural: "madraí", genitive: "madra")

    get review_path
    ids = session[ReviewsController::ROUND_KEY]["ids"]
    assert_empty QuizQuestion.where(id: ids).noun_form_cards
  end

  test "no more than one new noun form joins a round" do
    sign_in_as(@user)
    %i[dog house].each do |key|
      item = vocabulary_items(key)
      item.update!(plural: "#{item.irish}-pl", genitive: "#{item.irish}-gen")
      know_meaning(item)
    end

    get review_path
    ids = session[ReviewsController::ROUND_KEY]["ids"]
    assert_equal ReviewsController::NEW_FORMS, QuizQuestion.where(id: ids).grammar_of_word_cards.count
  end

  test "noun-form cards don't change the words a learner knows" do
    dog = vocabulary_items(:dog)
    dog.update!(plural: "madraí")
    know_meaning(dog)
    assert_includes @lesson.known_word_ids(@user), dog.id

    plural = QuizQuestion.find_by!(source: dog, direction: "plural")
    QuizReview.create!(user: @user, quiz_question: plural, box: 1, fsrs_state: 1, stability: 0.5, difficulty: 5.0, due_at: 1.hour.ago)
    assert_includes @lesson.known_word_ids(@user), dog.id
    assert_equal 1, Lesson.known_word_counts_for(@user)[@lesson.id]
  end

  test "a missed plural is listed to look at again without hiding the word from tricky words" do
    sign_in_as(@user)
    dog = vocabulary_items(:dog)
    dog.update!(plural: "dog-pl")
    know_meaning(dog)
    plural = QuizQuestion.find_by!(source: dog, direction: "plural")
    QuizReview.create!(user: @user, quiz_question: plural, box: 1, fsrs_state: 2, stability: 2.0, difficulty: 5.0,
                       times_correct: 1, due_at: 1.hour.ago, last_reviewed_at: 3.days.ago)
    meaning = QuizQuestion.find_by!(source: dog, direction: "ga_en")
    3.times do
      ReviewLog.create!(user: @user, quiz_question: meaning, prompt: meaning.prompt, correct: false,
                        answered_at: 1.day.ago, box_before: 1, box_after: 1)
    end

    get review_path
    session[ReviewsController::ROUND_KEY]["ids"].size.times do
      q = QuizQuestion.find(session[ReviewsController::ROUND_KEY]["ids"][session[ReviewsController::ROUND_KEY]["pos"]])
      if q == plural
        post answer_review_path, params: { question_id: q.id, rating: "again" }
      elsif q.self_rated?
        post answer_review_path, params: { question_id: q.id, rating: "good" }
      else
        post answer_review_path, params: { question_id: q.id, choice: q.answer }
      end
      get review_path
    end
    assert_match "Round complete", response.body
    assert_select "#missed-heading"
    assert_match "The plural of", response.body
    assert_select "[lang=ga]", text: "dog-pl"
    assert_match "Words to watch", response.body
  end

  test "a gender card for a word no longer marked as a noun stays out of the round" do
    sign_in_as(@user)
    dog = vocabulary_items(:dog)
    dog.update!(part_of_speech: "noun")
    know_meaning(dog)
    gender = QuizQuestion.find_by!(source: dog, direction: "gender")
    dog.update!(part_of_speech: "other")

    get review_path
    assert_not_includes Array(session[ReviewsController::ROUND_KEY]&.dig("ids")), gender.id
  end

  test "a noun's gender joins the round as a two-choice card once its meaning is right" do
    sign_in_as(@user)
    dog = vocabulary_items(:dog)
    dog.update!(part_of_speech: "noun")
    know_meaning(dog)

    get review_path
    gender = QuizQuestion.find_by!(source: dog, direction: "gender")
    ids = session[ReviewsController::ROUND_KEY]["ids"]
    assert_includes ids, gender.id

    ids.index(gender.id).times do
      q = QuizQuestion.find(session[ReviewsController::ROUND_KEY]["ids"][session[ReviewsController::ROUND_KEY]["pos"]])
      post answer_review_path, params: { question_id: q.id, choice: q.answer }
      get review_path
    end
    assert_select "[data-testid=gender-card]"
    assert_select "[lang=ga]", text: "madra"
    assert_select "button[name=choice]", count: 2
    assert_select "button[name=choice][value=m]", text: /Masculine/
    assert_select "button[name=rating]", count: 0

    post answer_review_path, params: { question_id: gender.id, choice: "f" }
    assert_response :success
    assert_match "Not quite", response.body
    assert_match "Feminine", response.body
    assert_select "[data-test=noun-forms]", count: 0
    assert_equal 1, QuizReview.find_by!(user: @user, quiz_question: gender).times_wrong
  end

  test "a gender card answered right before stays two-choice, never a Say it card" do
    sign_in_as(@user)
    dog = vocabulary_items(:dog)
    dog.update!(part_of_speech: "noun")
    know_meaning(dog)
    gender = QuizQuestion.find_by!(source: dog, direction: "gender")
    QuizReview.create!(user: @user, quiz_question: gender, box: 2, fsrs_state: 2, stability: 1.0, difficulty: 5.0,
                       times_correct: 2, due_at: 1.year.ago, last_reviewed_at: 3.days.ago)

    get review_path
    assert_equal gender.id, session[ReviewsController::ROUND_KEY]["ids"].first
    assert_select "[data-testid=gender-card]"
    post answer_review_path, params: { question_id: gender.id, rating: "good" }
    assert_match "Not quite", response.body, "a rating isn't accepted in place of a choice"
  end

  test "a word not marked as a noun is never asked for its gender" do
    sign_in_as(@user)
    dog = vocabulary_items(:dog)
    know_meaning(dog)
    get review_path
    assert_not QuizQuestion.exists?(source: dog, direction: "gender")
    assert_empty QuizQuestion.where(id: session[ReviewsController::ROUND_KEY]["ids"]).gender_cards
  end

  test "a missed gender card is listed by its word and gender, and doesn't make the word tricky" do
    sign_in_as(@user)
    dog = vocabulary_items(:dog)
    dog.update!(part_of_speech: "noun")
    know_meaning(dog)
    gender = QuizQuestion.find_by!(source: dog, direction: "gender")
    QuizReview.where(user: @user).update_all(due_at: 1.month.from_now)
    QuizReview.create!(user: @user, quiz_question: gender, box: 1, fsrs_state: 2, stability: 1.0, difficulty: 5.0,
                       times_correct: 1, due_at: 1.hour.ago, last_reviewed_at: 3.days.ago)

    get review_path
    session[ReviewsController::ROUND_KEY]["ids"].size.times do
      q = QuizQuestion.find(session[ReviewsController::ROUND_KEY]["ids"][session[ReviewsController::ROUND_KEY]["pos"]])
      if q == gender
        post answer_review_path, params: { question_id: q.id, choice: "f" }
      elsif q.self_rated?
        post answer_review_path, params: { question_id: q.id, rating: "good" }
      else
        post answer_review_path, params: { question_id: q.id, choice: q.answer }
      end
      get review_path
    end
    assert_select "#missed-heading"
    assert_select "li", text: /madra\s+Masculine/
    assert_no_match "Words to watch", response.body
  end
end
