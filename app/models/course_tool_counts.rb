# How much is waiting on each course tool, for the Course tools page (#447):
# a private work count for whoever opens the page, never a score, a badge or a
# nudge. One query each, from existing scopes; nothing is stored.
class CourseToolCounts
  # Course tools keys with a count, and how to work it out.
  def waiting
    @waiting ||= {
      proposals: CourseProposal.pending.count,
      learners: User.pending_approval.count,
      learner_questions: NativeQuestion.answered.where.missing(:proposal_evidence).count,
      flagged_replies: ChatMessage.flagged.count
    }.select { |_, count| count.positive? }
  end

  # Words whose Abairt recordings passed the check and wait for an editor, and
  # the lesson with the most of them (where the card leads).
  def recordings
    @recordings ||= begin
      by_lesson = RecordingSuggestion.pending.where(check_passed: true)
                                     .joins(:vocabulary_item)
                                     .group("vocabulary_items.lesson_id")
                                     .distinct.count(:vocabulary_item_id)
      lesson_id, = by_lesson.max_by { |id, count| [ count, -id ] }
      { count: by_lesson.values.sum, lesson: (Lesson.find_by(id: lesson_id) if lesson_id) }
    end
  end

  # Open slots (a place in a draft lesson waiting for Irish from a person), and
  # the lesson with the oldest one (where the card leads).
  def open_slots
    @open_slots ||= begin
      slots = LessonSlot.open
      { count: slots.count, lesson: slots.oldest_first.first&.lesson }
    end
  end
end
