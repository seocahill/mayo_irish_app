module LessonsHelper
  # How many other lessons a word list names beside a word taught there too.
  ALSO_IN_SHOWN = 3

  # "Also in Lesson 4, Lesson 11 and 1 more": links to the other lessons that
  # teach a word (RepeatedWords.elsewhere), each with its title for screen readers.
  def also_in_lessons(lessons)
    parts = lessons.first(ALSO_IN_SHOWN).map do |lesson|
      link_to lesson_path(lesson), class: "underline underline-offset-2 hover:text-ink inline-block py-2 -my-2" do
        safe_join([ t("lessons.show.also_in_lesson", number: lesson.number), tag.span(": #{lesson.title}", class: "sr-only") ])
      end
    end
    parts << t("lessons.show.also_in_more", count: lessons.size - ALSO_IN_SHOWN) if lessons.size > ALSO_IN_SHOWN
    t("lessons.show.also_in_html", lessons: to_sentence(parts))
  end

  # Rich text with its Irish marked (see SpeakableIrish): lang="ga" for screen
  # readers always, and the words to read aloud for the speakable controller,
  # which the lesson page only attaches when there's a voice to read them.
  def speakable_irish(rich_text)
    return rich_text if rich_text.blank?

    @course_language ||= CourseLanguage.current
    SpeakableIrish.new(rich_text.to_s, language: @course_language).to_html.html_safe
  end
end
