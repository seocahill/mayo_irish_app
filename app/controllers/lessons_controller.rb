class LessonsController < ApplicationController
  before_action :set_lesson, only: [:show, :edit, :update]
  before_action :require_admin, only: [:new, :create, :edit, :update]
  before_action :load_rule_phrases, only: [:edit, :update]

  def index
    @lessons = Lesson.visible_to(current_user).ordered
    @flagged_count = ChatMessage.flagged.count if current_user&.admin?
    @quiz_progress = {}
    @due_by_lesson = {}
    @opened_ids = Set.new
    # One grouped count for every lesson's word count, not one query per row.
    # This is every word in the list; progress counts out of recallable ones.
    @word_counts = VocabularyItem.group(:lesson_id).count
    if current_user
      @due_by_lesson = QuizReview.due_counts_by_lesson(current_user, @lessons.map(&:id))
      # Lessons with no words to learn show as done once opened, as on Today.
      @opened_ids = current_user.lesson_visits.pluck(:lesson_id).to_set
      known = Lesson.known_word_counts_for(current_user)
      # Out of the words that can be known: not those whose English is only a note.
      to_know = VocabularyItem.recallable.group(:lesson_id).count
      @quiz_progress = @lessons.each_with_object({}) do |lesson, h|
        h[lesson.id] = LessonProgress.new(
          known: known.fetch(lesson.id, 0),
          total: to_know.fetch(lesson.id, 0)
        )
      end
      # The lesson Today's path is working on, marked "You're here", and an
      # unopened introduction lesson Today says to start with, marked "Start here".
      path = DailyPath.new(current_user, word_counts: to_know, known_by_lesson: known)
      @start_lesson = path.start_lesson
      @current_lesson = path.current_lesson
    end
  end

  def new
    @lesson = Lesson.new(position: (Lesson.maximum(:position).to_i + 1))
  end

  def create
    @lesson = Lesson.new(lesson_params)
    @lesson.write_attribute(:vocabulary_notes, "")
    @lesson.write_attribute(:grammar, "")
    @lesson.write_attribute(:texts, "")
    @lesson.write_attribute(:exercises, "")
    if @lesson.save
      redirect_to edit_lesson_path(@lesson)
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show
    # Draft lessons (e.g. created via the MCP connector) are hidden from learners
    # until an admin publishes them. Editors can read them too (#455): the
    # course-design reports link to drafts.
    unless @lesson.published? || current_user&.course_designer?
      redirect_to(root_path, alert: t("lessons.flash.not_found")) and return
    end

    @known_word_ids = @lesson.known_word_ids(current_user)
    @quiz_progress = @lesson.progress_for(current_user, known_ids: @known_word_ids)
    # Admins can see the page as a learner would, without the admin controls.
    @preview = current_user&.admin? && params[:preview].present?
    # In preview, an admin sees the links a learner would (no drafts).
    reader = @preview ? nil : current_user
    @previous_lesson = @lesson.previous_lesson(reader)
    @next_lesson = @lesson.next_lesson(reader)
    @also_in = RepeatedWords.elsewhere(@lesson.vocabulary_items, lessons: Lesson.visible_to(reader))

    # An editor reading a draft (#455) is looking at it, not learning it: no
    # visit is recorded and the learner buttons are left off until it's out.
    @reading_draft = !@lesson.published? && !current_user&.admin?

    if current_user
      LessonVisit.record(user: current_user, lesson: @lesson) unless @reading_draft
      # Grammar / texts / exercises still come from the chat tutor's mastery
      # markers; vocabulary is now driven by the quiz tracker (source of truth).
      @section_progress = current_user.section_progresses
                                      .where(lesson: @lesson)
                                      .completed
                                      .where.not(section_type: "vocabulary")
                                      .pluck(:section_type)
                                      .to_set
      @section_progress << "vocabulary" if @quiz_progress.complete?
    else
      @section_progress = Set.new
    end
  end

  def edit
  end

  def update
    if @lesson.update(lesson_params)
      redirect_to lesson_path(@lesson), notice: t("lessons.flash.saved")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_lesson
    @lesson = Lesson.find_by!(number: params[:id])
  end

  # Each grammar rule's example phrases (its own, then its sections'), which of
  # them already have a review card, and the rules not in the review
  # (GrammarRule.not_in_review, worked out from the same phrases), in a few
  # queries for the whole editor (#514).
  def load_rule_phrases
    rules = @lesson.grammar_rules.includes(:grammar_sections).to_a
    sections = rules.flat_map(&:grammar_sections)
    phrases = Phrase.where(source_type: "GrammarRule", source_id: rules.map(&:id))
                    .or(Phrase.where(source_type: "GrammarSection", source_id: sections.map(&:id)))
                    .order(:position, :id).group_by { |p| [ p.source_type, p.source_id ] }
    @carded_phrase_ids = QuizQuestion.phrase_cards.where(source_id: phrases.values.flatten.map(&:id)).distinct.pluck(:source_id).to_set
    @rule_phrases = rules.to_h do |rule|
      [ rule.id, phrases.fetch([ "GrammarRule", rule.id ], []) +
                 rule.grammar_sections.flat_map { |s| phrases.fetch([ "GrammarSection", s.id ], []) } ]
    end
    @not_in_review_ids = @rule_phrases.reject { |_, list| list.any? { |p| p.reviewable? || @carded_phrase_ids.include?(p.id) } }.keys.to_set
  end

  def require_admin
    unless current_user&.admin?
      redirect_to root_path, alert: t("lessons.flash.not_authorised")
    end
  end

  # A blank Type in the word list never clears a classification made elsewhere
  # (for example from the gaps report while this form was open).
  def lesson_params
    permitted = permitted_lesson_params
    permitted[:vocabulary_items_attributes]&.each_value { |attrs| attrs.delete(:part_of_speech) if attrs[:part_of_speech].blank? }
    permitted
  end

  def permitted_lesson_params
    params.require(:lesson).permit(
      :title,
      :number,
      :position,
      :published,
      :vocabulary_notes,
      :vocabulary_notes_content,
      :grammar,
      :texts,
      :exercises,
      :tutor_prompt,
      :intro_video_url,
      :intro_video_transcript,
      vocabulary_items_attributes: [
        :id, :irish, :phonetic, :plural, :genitive, :gender, :part_of_speech, :english, :source, :notes, :position, :_destroy
      ]
    )
  end
end
