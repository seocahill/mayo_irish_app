# One-tap classification of a single word by an editor (recorded in the
# lesson's History like any other edit, so it can be undone). Marking a noun
# also sets its gender, so the editor confirms it as they tap: a noun's gender
# comes back in learners' reviews, and every word starts out masculine.
class VocabularyItemPartsOfSpeechController < ApplicationController
  before_action :require_admin

  def update
    item = VocabularyItem.find(params[:vocabulary_item_id])
    page = params[:page].to_i.clamp(1, 10_000)
    attributes = { part_of_speech: params[:part_of_speech] }
    if params[:part_of_speech] == "noun" && params[:gender].present?
      return refuse(page) unless VocabularyItem::GENDERS.key?(params[:gender])

      attributes[:gender] = params[:gender]
    end
    if params[:part_of_speech].present? && item.update(attributes)
      redirect_to vocabulary_gaps_path(page: page, anchor: "unclassified"), notice: t(".saved", word: item.irish)
    else
      refuse(page)
    end
  end

  private

  def refuse(page)
    redirect_to vocabulary_gaps_path(page: page, anchor: "unclassified"), alert: t("vocabulary_item_parts_of_speech.update.invalid")
  end
end
