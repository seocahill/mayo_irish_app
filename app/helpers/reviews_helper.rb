module ReviewsHelper
  # Data for a review answer form: answers tapped with no signal are held on the
  # card and sent when it's back (held_answer_controller.js).
  def held_answer_form_data
    { turbo: false, controller: "held-answer", action: "submit->held-answer#hold",
      held_answer_held_text_value: t("reviews.held_answer"), held_answer_sending_text_value: t("reviews.sending_answer") }
  end

  # Classes for an answer button while one is held: the chosen one marked, the others dimmed.
  HELD_ANSWER_BUTTON_CLASSES = "aria-pressed:border-ink aria-pressed:bg-canvas disabled:opacity-50 disabled:pointer-events-none".freeze

  # "The plural of bád?" for a noun-form review card, with the word marked as Irish.
  def noun_form_prompt(question)
    word = tag.span(question.prompt, lang: "ga", class: "italic")
    if question.direction == "plural"
      t("reviews.show.noun_form.prompt_plural_html", word: word)
    else
      t("reviews.show.noun_form.prompt_genitive_html", word: word)
    end
  end

  # "Masculine" or "Feminine" for the course's "m" or "f" (blank for anything else).
  def gender_name(gender)
    case gender
    when "m" then t("reviews.noun_forms.masculine")
    when "f" then t("reviews.noun_forms.feminine")
    else ""
    end
  end

  # The eyebrow over a noun-form card.
  def noun_form_label(question)
    question.direction == "plural" ? t("reviews.show.noun_form.plural") : t("reviews.show.noun_form.genitive")
  end
end
