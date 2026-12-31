require "test_helper"

class LearnerGrammarTest < ActiveSupport::TestCase
  setup do
    @learner = users(:two)
  end

  test "lists used lessons in course order and counts the same lessons as the grammar milestone" do
    one = lessons(:one)
    early = Lesson.create!(number: 0, title: "Lesson Zero", position: 0)
    hidden = Lesson.create!(number: 5, title: "Lesson Five", position: 5, published: false)
    [ one, early, hidden ].each do |lesson|
      SectionProgress.create!(user: @learner, lesson: lesson, section_type: "grammar", completed_at: 1.day.ago)
    end

    grammar = LearnerGrammar.new(@learner)

    assert_equal [ early, one ], grammar.entries.map(&:lesson)
    assert_equal 3, grammar.count
    assert_equal 1, grammar.unlisted_count
    assert_equal Milestones.new(@learner).send(:grammar_lessons), grammar.count
  end

  test "an admin sees unpublished lessons listed" do
    hidden = Lesson.create!(number: 5, title: "Lesson Five", position: 5, published: false)
    SectionProgress.create!(user: users(:admin), lesson: hidden, section_type: "grammar", completed_at: 1.day.ago)

    grammar = LearnerGrammar.new(users(:admin))

    assert_equal [ hidden ], grammar.entries.map(&:lesson)
    assert_equal 0, grammar.unlisted_count
  end
end
