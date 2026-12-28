# One daily review across every lesson the learner has started: the due words
# the learner is most likely to have forgotten first (so after a break, one
# round takes the ones that matter most), then a few new ones from the current
# lesson.
class ReviewsController < ApplicationController
  ROUND_SIZE = DailyPath::REVIEW_ROUND_SIZE
  NEW_WORDS = 3
  NEW_EXERCISES = 1
  NEW_FORMS = 1
  LAZY_SYNC_LIMIT = 50
  ROUND_KEY = "daily_review_round".freeze

  def show
    round = session[ROUND_KEY]

    if round && round["pos"].to_i >= round["ids"].size
      @correct = round["correct"].to_i
      @answered = round["ids"].size
      session.delete(ROUND_KEY)
      @forecast = QuizReview.forecast_for(current_user)
      @missed = missed_questions(round)
      @tricky = ReviewLog.tricky_words_for(current_user, except: @missed.select { |q| q.source_type == "VocabularyItem" && q.meaning? }.map(&:source_id))
      @next_step = DailyPath.new(current_user).next_step_after_review
      return render :summary
    end

    round ||= start_round
    if round.nil?
      @forecast = QuizReview.forecast_for(current_user)
      @tricky = ReviewLog.tricky_words_for(current_user)
      @next_step = DailyPath.new(current_user).next_step_after_review
      return render :empty
    end

    @question = QuizQuestion.includes(:lesson).find_by(id: round["ids"][round["pos"]])
    return skip_unavailable(round) unless @question && answerable?(@question) && still_wanted?(round)

    @position = round["pos"] + 1
    @count = round["ids"].size
    # A gender card stays a two-choice question: there is nothing to say aloud.
    @say_it = @question.self_rated? || (!@question.gender? && QuizReview.say_it?(current_user, @question))
  end

  def answer
    round = session[ROUND_KEY]
    return redirect_to review_path if round.nil?

    @question = QuizQuestion.find_by(id: params[:question_id])
    return redirect_to review_path if @question.nil? || round["ids"][round["pos"]] != @question.id

    review = QuizReview.find_or_initialize_by(user: current_user, quiz_question: @question)
    rating = params[:rating].to_s.to_sym
    if QuizReview::RATINGS.key?(rating) && (@question.self_rated? || (!@question.gender? && QuizReview.say_it?(current_user, @question)))
      # A "Say it" or exercise card: the learner marks themselves, nothing is graded for them.
      @self_rated = true
      @correct = rating != :again
      review.record_answer(correct: @correct, rating: rating)
    else
      @choice = params[:choice].to_s
      @correct = @choice.casecmp?(@question.answer)
      review.record_answer(correct: @correct)
    end

    round["pos"] += 1
    round["correct"] += 1 if @correct
    (round["missed"] ||= []) << @question.id unless @correct
    session[ROUND_KEY] = round
    @last = round["pos"] >= round["ids"].size
  end

  def reset
    session.delete(ROUND_KEY)
    redirect_to root_path
  end

  private

  # The questions answered wrongly this round, in the order they came up.
  def missed_questions(round)
    ids = Array(round["missed"]).uniq
    return [] if ids.empty?

    QuizQuestion.where(id: ids).includes(:source, :lesson).sort_by { |q| ids.index(q.id) }
                .uniq { |q| [ q.source_type, q.source_id, !q.meaning? && q.direction ] }
  end

  # An exercise card whose answer an editor has removed since the round began.
  def answerable?(question)
    QuizQuestion.still_answerable.exists?(question.id)
  end

  # A word the learner has answered elsewhere since the round began (for
  # example in a lesson quiz) is skipped, so FSRS isn't run on it early.
  def still_wanted?(round)
    review = QuizReview.find_by(user: current_user, quiz_question_id: @question.id)
    review.nil? || review.due_at.nil? || review.due_at <= Time.current
  end

  def skip_unavailable(round)
    round["pos"] += 1
    session[ROUND_KEY] = round
    redirect_to review_path
  end

  def start_round
    ids = build_queue
    return nil if ids.empty?

    session[ROUND_KEY] = { "ids" => ids, "pos" => 0, "correct" => 0 }
  end

  def build_queue
    visible = Lesson.visible_to(current_user).select(:id)
    due_ids = QuizReview.due.where(user: current_user)
                        .joins(:quiz_question).where(quiz_questions: { lesson_id: visible })
                        .merge(QuizQuestion.still_answerable)
                        .order(QuizReview.most_forgotten_first, :due_at).limit(ROUND_SIZE).pluck(:quiz_question_id)
    due_ids += new_ids(ROUND_SIZE - due_ids.size) if due_ids.size < ROUND_SIZE
    due_ids.first(ROUND_SIZE)
  end

  # A few unseen questions from the lesson the learner is on, only on top of due
  # words and never more than NEW_WORDS. One of them may be an exercise the
  # editors have answered (see new_exercise_ids), so grammar comes back too,
  # and one a noun's plural, genitive or gender for a word they know (new_form_ids).
  def new_ids(room)
    limit = [ room, NEW_WORDS ].min
    lesson = DailyPath.new(current_user).current_lesson
    exercises = new_exercise_ids(lesson).first([ limit, NEW_EXERCISES ].min)
    forms = new_form_ids([ limit - exercises.size, NEW_FORMS ].min)
    return exercises + forms unless lesson

    QuizQuestion.sync_for(lesson)
    words = lesson.quiz_questions.word_cards.still_answerable.where.not(id: seen_ids).pluck(:id).shuffle.first(limit - exercises.size - forms.size)
    (words + exercises + forms).shuffle
  end

  # Up to n unseen plural, genitive and gender cards for words whose meaning
  # the learner has answered right at least once (in review or a lesson quiz),
  # in visible lessons, earliest lesson first. Words given forms or a gender
  # before these cards existed get them here, once.
  def new_form_ids(n)
    return [] unless n.positive?

    answered = QuizReview.where(user: current_user, times_correct: 1..).joins(:quiz_question)
                         .merge(QuizQuestion.meaning_cards).select("quiz_questions.source_id")
    items = VocabularyItem.where(id: answered, lesson_id: Lesson.visible_to(current_user).select(:id))
    with_forms = items.where("TRIM(COALESCE(plural, '')) <> '' OR TRIM(COALESCE(genitive, '')) <> ''")
    with_gender = items.where(part_of_speech: "noun", gender: QuizQuestion::GENDERS)
    # A bounded batch per visit, so a learner who already knows many words
    # doesn't build all their cards in one request; the rest follow next time.
    QuizQuestion.sync_noun_forms(
      with_forms.where.not(id: QuizQuestion.noun_form_cards.select(:source_id))
        .or(with_gender.where.not(id: QuizQuestion.gender_cards.select(:source_id)))
        .limit(LAZY_SYNC_LIMIT)
    )
    QuizQuestion.grammar_of_word_cards.still_answerable.where(source_id: items.select(:id)).where.not(id: seen_ids)
                .joins(:lesson).order("lessons.position", Arel.sql("RANDOM()")).limit(n).pluck(:id)
  end

  # Unseen exercise cards from the lesson the learner is on, then from the
  # lessons they have already started, earliest lesson first, so an answer an
  # editor writes for a finished lesson still reaches them.
  def new_exercise_ids(current)
    started = QuizQuestion.where(id: seen_ids).select(:lesson_id)
    lesson_ids = [ current&.id, *Lesson.visible_to(current_user).where(id: started).ordered.pluck(:id) ].compact.uniq
    return [] if lesson_ids.empty?

    QuizQuestion.sync_exercises(lesson_ids)
    unseen = QuizQuestion.exercise_cards.still_answerable.where(lesson_id: lesson_ids).where.not(id: seen_ids)
                         .pluck(:id, :lesson_id)
    unseen.sort_by { |_, lesson_id| [ lesson_ids.index(lesson_id), rand ] }.map(&:first)
  end

  def seen_ids
    QuizReview.where(user: current_user).select(:quiz_question_id)
  end
end
