require "test_helper"

class HardGendersTest < ActiveSupport::TestCase
  setup do
    @dog = vocabulary_items(:dog)
    @house = vocabulary_items(:house)
    @dog.update!(part_of_speech: "noun")
    @house.update!(part_of_speech: "noun")
    @learner = users(:two)
    @other = users(:newcomer)
  end

  def answer(user, item, correct:, at: 1.day.ago)
    question = QuizQuestion.find_by!(source: item, direction: "gender")
    ReviewLog.create!(user: user, quiz_question: question, prompt: question.prompt, correct: correct,
                      answered_at: at, box_before: 1, box_after: 1)
  end

  test "lists nouns by share of wrong answers, counting each learner who got it wrong" do
    answer(@learner, @dog, correct: false)
    answer(@other, @dog, correct: false)
    answer(@other, @dog, correct: true)
    answer(@learner, @house, correct: false)
    3.times { answer(@learner, @house, correct: true) }

    rows = HardGenders.new.rows

    assert_equal [ @dog, @house ], rows.map(&:item)
    assert_equal [ 3, 2, 2, 67 ], [ rows.first.answers, rows.first.misses, rows.first.learners, rows.first.miss_percent ]
    assert_equal [ 4, 1, 1, 25 ], [ rows.second.answers, rows.second.misses, rows.second.learners, rows.second.miss_percent ]
  end

  test "a tie in share goes to more misses, then to the word" do
    [ false, true, true ].each { |correct| answer(@learner, @dog, correct: correct) }
    [ false, false, true, true, true, true ].each { |correct| answer(@learner, @house, correct: correct) }
    assert_equal [ @house, @dog ], HardGenders.new.rows.map(&:item)

    ReviewLog.delete_all
    [ false, true, true ].each { |correct| answer(@learner, @house, correct: correct) }
    [ false, true, true ].each { |correct| answer(@learner, @dog, correct: correct) }
    assert_equal [ @dog, @house ], HardGenders.new.rows.map(&:item), "madra before teach"
  end

  test "leaves out too few answers, none wrong, old answers, admins and unapproved learners" do
    2.times { answer(@learner, @dog, correct: false) }
    3.times { answer(@learner, @house, correct: true) }
    3.times { answer(@learner, @house, correct: false, at: (HardGenders::DAYS + 1).days.ago) }
    3.times { answer(users(:admin), @house, correct: false) }
    3.times { answer(users(:one), @house, correct: false) }

    assert_empty HardGenders.new.rows
  end

  test "meaning, plural and genitive cards never count" do
    @dog.update!(plural: "madraí")
    QuizQuestion.sync_for(@dog.lesson)
    QuizQuestion.where(source: @dog).where.not(direction: "gender").find_each do |question|
      3.times do
        ReviewLog.create!(user: @learner, quiz_question: question, prompt: question.prompt, correct: false,
                          answered_at: 1.day.ago, box_before: 1, box_after: 1)
      end
    end

    assert_empty HardGenders.new.rows
  end

  test "the limit caps the list, and a deleted word drops out" do
    3.times { answer(@learner, @dog, correct: false) }
    3.times { answer(@learner, @house, correct: false) }

    assert_equal 1, HardGenders.new(limit: 1).rows.size

    @house.destroy!
    assert_equal [ @dog ], HardGenders.new.rows.map(&:item)
  end

  test "limit nil lists every row" do
    3.times { answer(@learner, @dog, correct: false) }
    3.times { answer(@learner, @house, correct: false) }

    assert_equal 1, HardGenders.new(limit: 1).rows.size
    assert_equal 2, HardGenders.new(limit: nil).rows.size
  end
end
