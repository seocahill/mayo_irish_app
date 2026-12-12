require "test_helper"

class HardPhrasesTest < ActiveSupport::TestCase
  setup do
    @lesson = lessons(:one)
    @learner = users(:two)
    @other = users(:newcomer)
    @rule = grammar_rules(:one)
    @section = grammar_sections(:one)
    @from_rule = @lesson.phrases.create!(irish: "Tá sé fuar", english: "it is cold", source: @rule)
    @from_section = @lesson.phrases.create!(irish: "Tá mé go maith", english: "I am well", source: @section)
    @plain = @lesson.phrases.create!(irish: "Slán leat", english: "goodbye")
    QuizQuestion.sync_for(@lesson)
  end

  def answer(user, phrase, correct:, at: 1.day.ago, direction: "ga_en")
    question = QuizQuestion.find_by!(source: phrase, direction: direction)
    ReviewLog.create!(user: user, quiz_question: question, prompt: question.prompt, correct: correct,
                      answered_at: at, box_before: 1, box_after: 1)
  end

  test "lists phrases by share of wrong answers, counting both directions and each learner who missed" do
    answer(@learner, @from_rule, correct: false)
    answer(@learner, @from_rule, correct: false, direction: "en_ga")
    answer(@other, @from_rule, correct: false)
    answer(@other, @from_rule, correct: true)
    answer(@learner, @plain, correct: false)
    3.times { answer(@learner, @plain, correct: true) }

    rows = HardPhrases.new.rows

    assert_equal [ @from_rule, @plain ], rows.map(&:phrase)
    assert_equal [ 4, 3, 2, 75 ], [ rows.first.answers, rows.first.misses, rows.first.learners, rows.first.miss_percent ]
    assert_equal [ 4, 1, 1, 25 ], [ rows.second.answers, rows.second.misses, rows.second.learners, rows.second.miss_percent ]
  end

  test "each row names the grammar rule its phrase comes from, through a section too" do
    [ @from_rule, @from_section, @plain ].each { |phrase| 3.times { answer(@learner, phrase, correct: false) } }

    rules = HardPhrases.new.rows.to_h { |row| [ row.phrase, row.grammar_rule ] }

    assert_equal @rule, rules[@from_rule]
    assert_equal @section.grammar_rule, rules[@from_section]
    assert_nil rules[@plain]
  end

  test "a phrase from an exercise has no grammar rule" do
    from_exercise = @lesson.phrases.create!(irish: "Dia dhuit", english: "hello", source: exercises(:one))
    QuizQuestion.sync_for(@lesson)
    3.times { answer(@learner, from_exercise, correct: false) }

    assert_nil HardPhrases.new.rows.find { |row| row.phrase == from_exercise }.grammar_rule
  end

  test "grammar rules and their lessons are loaded with the rows" do
    [ @from_rule, @from_section ].each { |phrase| 3.times { answer(@learner, phrase, correct: false) } }
    rows = HardPhrases.new.rows

    queries = 0
    counter = ->(*, payload) { queries += 1 unless payload[:name] == "SCHEMA" }
    ActiveSupport::Notifications.subscribed(counter, "sql.active_record") do
      rows.each { |row| row.grammar_rule.lesson.display_title }
    end
    assert_equal 0, queries
  end

  test "leaves out phrases with too few answers, none wrong, old answers, admins and unapproved learners" do
    2.times { answer(@learner, @from_rule, correct: false) }
    3.times { answer(@learner, @plain, correct: true) }
    3.times { answer(@learner, @from_section, correct: false, at: (HardPhrases::DAYS + 1).days.ago) }
    3.times { answer(users(:admin), @from_section, correct: false) }
    3.times { answer(users(:one), @from_section, correct: false) }

    assert_empty HardPhrases.new.rows
  end

  test "word answers are not counted as phrases" do
    question = @lesson.quiz_questions.find_by!(source: vocabulary_items(:dog), direction: "ga_en")
    3.times do
      ReviewLog.create!(user: @learner, quiz_question: question, prompt: question.prompt, correct: false,
                        answered_at: 1.day.ago, box_before: 1, box_after: 1)
    end

    assert_empty HardPhrases.new.rows
  end

  test "limit nil lists every row" do
    [ @from_rule, @plain ].each { |phrase| 3.times { answer(@learner, phrase, correct: false) } }

    assert_equal 1, HardPhrases.new(limit: 1).rows.size
    assert_equal 2, HardPhrases.new(limit: nil).rows.size
  end
end
