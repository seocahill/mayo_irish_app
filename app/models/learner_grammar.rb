# The lessons whose grammar the tutor saw the learner use in conversation (a
# completed grammar section, marked in the lesson's chat), in course order, so
# the grammar line under "What you can do" on Today can be checked lesson by
# lesson. The count is every one, as Milestones#grammar_lessons counts them; a
# lesson the learner can no longer open is counted but not listed. Read-only.
class LearnerGrammar
  Entry = Data.define(:lesson, :rules, :used_at)

  def initialize(user)
    @user = user
  end

  def entries
    @entries ||= begin
      used = progresses.pluck(:lesson_id, :completed_at).to_h
      Lesson.visible_to(@user).where(id: used.keys).ordered.includes(:grammar_rules).map do |lesson|
        Entry.new(lesson: lesson, rules: lesson.grammar_rules.to_a, used_at: used[lesson.id])
      end
    end
  end

  def count
    @count ||= progresses.count
  end

  # Lessons counted but not listed, because the learner can't open them now.
  def unlisted_count = count - entries.size

  private

  def progresses = @user.section_progresses.completed.where(section_type: "grammar")
end
