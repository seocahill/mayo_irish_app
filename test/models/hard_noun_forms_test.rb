require "test_helper"

class HardNounFormsTest < ActiveSupport::TestCase
  setup do
    @dog = vocabulary_items(:dog)
    @house = vocabulary_items(:house)
    @dog.update!(plural: "madraí", genitive: "madra")
    @house.update!(plural: "tithe")
    QuizQuestion.sync_for(@dog.lesson)
    @learner = users(:two)
    @other = users(:newcomer)
  end

  def answer(user, item, direction, correct:, at: 1.day.ago)
    question = QuizQuestion.find_by!(source: item, direction: direction)
    ReviewLog.create!(user: user, quiz_question: question, prompt: question.prompt, correct: correct,
                      answered_at: at, box_before: 1, box_after: 1)
  end

  test "lists each form by share of Again, counting each learner who rated it Again" do
    answer(@learner, @dog, "plural", correct: false)
    answer(@other, @dog, "plural", correct: false)
    answer(@other, @dog, "plural", correct: true)
    answer(@learner, @house, "plural", correct: false)
    3.times { answer(@learner, @house, "plural", correct: true) }

    rows = HardNounForms.new.rows

    assert_equal [ [ @dog, "plural" ], [ @house, "plural" ] ], rows.map { |row| [ row.item, row.direction ] }
    assert_equal [ 3, 2, 2, 67 ], [ rows.first.answers, rows.first.misses, rows.first.learners, rows.first.miss_percent ]
    assert_equal [ 4, 1, 1, 25 ], [ rows.second.answers, rows.second.misses, rows.second.learners, rows.second.miss_percent ]
    assert_equal "madraí", rows.first.form
  end

  test "a tie in share goes to more misses, then to the word, then genitive before plural" do
    [ false, true, true ].each { |correct| answer(@learner, @dog, "plural", correct: correct) }
    [ false, false, true, true, true, true ].each { |correct| answer(@learner, @house, "plural", correct: correct) }
    assert_equal [ @house, @dog ], HardNounForms.new.rows.map(&:item)

    ReviewLog.delete_all
    [ false, true, true ].each { |correct| answer(@learner, @house, "plural", correct: correct) }
    [ false, true, true ].each { |correct| answer(@learner, @dog, "genitive", correct: correct) }
    [ false, true, true ].each { |correct| answer(@learner, @dog, "plural", correct: correct) }
    assert_equal [ [ @dog, "genitive" ], [ @dog, "plural" ], [ @house, "plural" ] ],
                 HardNounForms.new.rows.map { |row| [ row.item, row.direction ] }, "madra before teach"
  end

  test "a word's plural and genitive are listed apart" do
    3.times { answer(@learner, @dog, "plural", correct: false) }
    [ false, true, true ].each { |correct| answer(@learner, @dog, "genitive", correct: correct) }

    rows = HardNounForms.new.rows

    assert_equal %w[plural genitive], rows.map(&:direction)
    assert_equal [ "madraí", "madra" ], rows.map(&:form)
  end

  test "leaves out too few answers, none Again, old answers, admins and unapproved learners" do
    2.times { answer(@learner, @dog, "plural", correct: false) }
    3.times { answer(@learner, @house, "plural", correct: true) }
    3.times { answer(@learner, @house, "plural", correct: false, at: (HardNounForms::DAYS + 1).days.ago) }
    3.times { answer(users(:admin), @house, "plural", correct: false) }
    3.times { answer(users(:one), @house, "plural", correct: false) }

    assert_empty HardNounForms.new.rows
  end

  test "meaning and gender cards never count" do
    @dog.update!(part_of_speech: "noun")
    QuizQuestion.sync_for(@dog.lesson)
    QuizQuestion.where(source: @dog).where.not(direction: QuizQuestion::FORM_DIRECTIONS).find_each do |question|
      3.times do
        ReviewLog.create!(user: @learner, quiz_question: question, prompt: question.prompt, correct: false,
                          answered_at: 1.day.ago, box_before: 1, box_after: 1)
      end
    end

    assert_empty HardNounForms.new.rows
  end

  test "the limit caps the list, and a deleted word drops out" do
    3.times { answer(@learner, @dog, "plural", correct: false) }
    3.times { answer(@learner, @house, "plural", correct: false) }

    assert_equal 1, HardNounForms.new(limit: 1).rows.size

    @house.destroy!
    assert_equal [ @dog ], HardNounForms.new.rows.map(&:item)
  end

  test "limit nil lists every row" do
    3.times { answer(@learner, @dog, "plural", correct: false) }
    3.times { answer(@learner, @house, "plural", correct: false) }

    assert_equal 1, HardNounForms.new(limit: 1).rows.size
    assert_equal 2, HardNounForms.new(limit: nil).rows.size
  end
end
