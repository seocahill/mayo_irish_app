# One page linking the admin-only course-design tools.
class CourseToolsController < ApplicationController
  before_action :require_admin

  TOOLS = {
    gaps: :vocabulary_gaps_path,
    where_taught: :where_taught_path,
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

  def show
    @tools = TOOLS
  end
end
