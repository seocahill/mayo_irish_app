# One page linking the course-design tools, with how much is waiting on each
# (#447). Editors (course designers, #455) see only the reports that read the
# course and what learners find hard; the tools that change things or show
# learners stay admin-only.
class CourseToolsController < ApplicationController
  before_action :require_course_designer

  TOOLS = {
    gaps: :vocabulary_gaps_path,
    where_taught: :where_taught_path,
    abairt_usage: :abairt_usage_path,
    repeated_words: :repeated_words_path,
    hard_words: :hard_words_path,
    hard_phrases: :hard_phrases_path,
    hard_exercises: :hard_exercises_path,
    hard_genders: :hard_genders_path,
    hard_noun_forms: :hard_noun_forms_path,
    hard_clips: :hard_clips_path,
    hard_recordings: :hard_recordings_path,
    learner_questions: :learner_questions_path,
    proposals: :course_proposals_path,
    substitutions: :dialect_substitutions_path,
    usage: :usage_path,
    learners: :learners_path,
    flagged_replies: :flagged_replies_path
  }.freeze

  EDITOR_TOOLS = %i[
    where_taught abairt_usage repeated_words hard_words hard_phrases hard_exercises
    hard_genders hard_noun_forms hard_clips hard_recordings
  ].freeze

  def show
    @admin = current_user.admin?
    @tools = @admin ? TOOLS : TOOLS.slice(*EDITOR_TOOLS)
    @counts = CourseToolCounts.new
  end
end
