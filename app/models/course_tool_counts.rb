# How much is waiting on each course tool, for the Course tools page (#447):
# a private work count for whoever opens the page, never a score, a badge or a
# nudge. A few cheap queries from existing scopes; nothing is stored.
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
  # the lesson with the most of them (where the card leads). Only words still
  # open to Abairt recordings, as on the lesson's Abairt recordings page, so a
  # word that has since been given its own recording doesn't count.
  def recordings
    @recordings ||= begin
      by_lesson = RecordingSuggestion.pending.where(check_passed: true)
                                     .joins(:vocabulary_item)
                                     .merge(VocabularyItem.open_to_abairt_recordings)
                                     .group("vocabulary_items.lesson_id")
                                     .distinct.count(:vocabulary_item_id)
      lesson_id, = by_lesson.max_by { |id, count| [ count, -id ] }
      { count: by_lesson.values.sum, lesson: (Lesson.find_by(id: lesson_id) if lesson_id) }
    end
  end

  # Open slots in draft lessons (a place waiting for Irish from a person), and
  # the draft with the oldest one (where the card leads). Slots left open on a
  # published lesson don't count: the card is about drafts.
  def open_slots
    @open_slots ||= begin
      slots = LessonSlot.open.joins(:lesson).where(lessons: { published: false })
      { count: slots.count, lesson: slots.oldest_first.includes(:lesson).first&.lesson }
    end
  end
end
