require "test_helper"

class LearnerWeeksTest < ActiveSupport::TestCase
  setup do
    @learner = users(:two)
    QuizQuestion.sync_for(lessons(:one))
    @question = QuizQuestion.first
  end

  test "splits answers, clips and minutes spoken into weeks, newest first" do
    travel_to Time.zone.parse("2026-10-28 12:00") do
      answered(correct: true)
      answered(correct: false)
      answered(correct: true, at: 1.week.ago)
      answered(correct: true, at: 20.weeks.ago)
      @learner.listens.create!(listening_clip: clip, understood: true, created_at: 1.week.ago)
      chat = @learner.chat_sessions.create!(lesson: lessons(:one), kind: :conversation)
      2.times { chat.chat_messages.create!(role: "user", content: "spoken", spoken_seconds: 30) }
      ListeningDay.add(@learner, 150, on: Date.new(2026, 10, 27))
      ListeningDay.add(@learner, 90, on: Date.new(2026, 10, 26))
      ListeningDay.add(@learner, 600, on: Date.new(2026, 10, 25))
      ListeningDay.add(@learner, 6000, on: Date.new(2026, 6, 1))

      this_week, last_week = LearnerWeeks.new(@learner).weeks

      assert_equal [ Date.new(2026, 10, 26), 2, 1, 0, 1, 4 ],
                   this_week.to_h.values_at(:starts_on, :answers, :correct, :clips, :minutes_spoken, :minutes_listened)
      assert_equal [ Date.new(2026, 10, 19), 1, 1, 1, 0, 10 ],
                   last_week.to_h.values_at(:starts_on, :answers, :correct, :clips, :minutes_spoken, :minutes_listened)
      assert_not this_week.quiet?
    end
  end

  test "minutes spoken include recording yourself" do
    travel_to Time.zone.parse("2026-10-28 12:00") do
      2.times { SpeakingDay.add(@learner, 30) }
      SpeakingDay.add(@learner, 30, on: Date.new(2026, 10, 26))
      SpeakingDay.add(@learner, 60, on: Date.new(2026, 10, 25))

      this_week, last_week = LearnerWeeks.new(@learner).weeks

      assert_equal [ 2, 1 ], [ this_week.minutes_spoken, last_week.minutes_spoken ]
      assert_not this_week.quiet?
    end
  end

  test "counts the course words met for the first time each week" do
    travel_to Time.zone.parse("2026-10-28 12:00") do
      house_ga, house_en = QuizQuestion.meaning_cards.where(source: vocabulary_items(:house)).order(:direction).to_a
      dog = QuizQuestion.meaning_cards.find_by!(source: vocabulary_items(:dog), direction: "ga_en")
      water = QuizQuestion.meaning_cards.find_by!(source: vocabulary_items(:water), direction: "ga_en")
      book = QuizQuestion.meaning_cards.find_by!(source: vocabulary_items(:book), direction: "ga_en")
      answered(correct: true, question: house_ga, at: 1.week.ago)
      answered(correct: false, question: house_en) # both directions are one word, met last week
      answered(correct: false, question: dog)
      answered(correct: true, question: dog)
      answered(correct: true, question: water)
      answered(correct: true, question: book, at: 20.weeks.ago) # met before the eight weeks
      answered(correct: true, question: book)
      users(:one).review_logs.create!(quiz_question: water, prompt: "x", correct: true, box_before: 1, box_after: 1, answered_at: 1.week.ago)
      # Not a word's meaning, or no longer a card: not counted.
      plural_card = QuizQuestion.create!(lesson: lessons(:one), source: vocabulary_items(:dog), direction: "plural", prompt: "madra", answer: "madraí")
      answered(correct: true, question: plural_card)
      answered(correct: true, question: nil)

      this_week, last_week, earlier = LearnerWeeks.new(@learner).weeks

      assert_equal [ 2, 1, 0 ], [ this_week.new_words, last_week.new_words, earlier.new_words ]
    end
  end

  test "counts the phrases practised for the first time each week, apart from words" do
    travel_to Time.zone.parse("2026-10-28 12:00") do
      fine, home, bye = [ [ "Tá sé go breá", "It is fine" ], [ "Slán abhaile", "Safe home" ], [ "Slán", "Goodbye" ] ]
                        .map { |ga, en| lessons(:one).phrases.create!(irish: ga, english: en) }
      QuizQuestion.sync_for(lessons(:one))
      cards = ->(phrase) { QuizQuestion.where(source: phrase).order(:direction).to_a }
      answered(correct: true, question: cards.(fine).first, at: 1.week.ago)
      answered(correct: false, question: cards.(fine).last) # both cards are one phrase, met last week
      answered(correct: true, question: cards.(home).first)
      answered(correct: true, question: cards.(home).last)
      answered(correct: true, question: cards.(bye).first, at: 20.weeks.ago) # met before the eight weeks
      answered(correct: true, question: cards.(bye).first)
      answered(correct: true, question: QuizQuestion.meaning_cards.find_by!(source: vocabulary_items(:dog), direction: "ga_en"))

      this_week, last_week, earlier = LearnerWeeks.new(@learner).weeks

      assert_equal [ 1, 1, 0 ], [ this_week.new_phrases, last_week.new_phrases, earlier.new_phrases ]
      assert_equal 1, this_week.new_words
    end
  end

  test "covers eight weeks, quiet ones included" do
    weeks = LearnerWeeks.new(@learner).weeks

    assert_equal [ 0 ] * 8, weeks.map(&:answers)
    assert weeks.all?(&:quiet?)
  end

  private

  def answered(correct:, at: Time.current, question: @question)
    @learner.review_logs.create!(quiz_question: question, prompt: "teach", correct: correct, box_before: 1, box_after: 1, answered_at: at)
  end

  def clip
    ListeningClip.create!(vocabulary_item: vocabulary_items(:house), abairt_entry_id: 1, irish: "one teach two", english: "a phrase",
                          audio_url: "https://clips.test/1", word_count: 3)
  end
end
