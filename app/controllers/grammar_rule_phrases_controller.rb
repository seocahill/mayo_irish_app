# Admins: add an example phrase to a grammar rule from the lesson editor, so
# the rule comes back in learners' daily review (#514). The Irish and English
# are the designer's own; only a new phrase is created.
class GrammarRulePhrasesController < ApplicationController
  before_action :require_admin

  def create
    rule = GrammarRule.find(params[:grammar_rule_id])
    phrase = rule.phrases.new(phrase_params.merge(lesson: rule.lesson,
                                                  position: rule.lesson.phrases.maximum(:position).to_i + 1))
    back = edit_lesson_path(rule.lesson, anchor: helpers.dom_id(rule, :phrases))
    if phrase.save
      redirect_to back, notice: t(".added", rule: rule.title)
    else
      redirect_to back, alert: t(".irish_needed")
    end
  end

  private

  def phrase_params
    params.require(:phrase).permit(:irish, :english).to_h.transform_values { |v| v.to_s.strip.presence }
  end
end
