require "test_helper"

class WordLocatorTest < ActiveSupport::TestCase
  test "matches Irish or English, with counts" do
    item = vocabulary_items(:dog)
    QuizQuestion.create!(lesson: item.lesson, source: item, direction: "ga_en", prompt: "madra", answer: "dog", distractors: [])

    match = WordLocator.new(" DOG ").matches.sole
    assert_equal item, match.item
    assert_equal 1, match.quiz_questions
    assert_equal 0, match.listening_clips
    assert_not match.has_recording
  end

  test "matches part of an Irish word" do
    assert_equal [ vocabulary_items(:dog) ], WordLocator.new("adr").matches.map(&:item)
  end

  test "a term shorter than two letters finds nothing" do
    locator = WordLocator.new("m")
    assert_not locator.valid?
    assert_empty locator.matches
    assert_empty locator.phrase_lessons
    assert_empty locator.exercise_lessons
  end

  test "wildcards are taken literally" do
    assert_empty WordLocator.new("%_").matches
  end

  test "counts a word's meaning cards, not its plural and genitive cards" do
    item = vocabulary_items(:dog)
    QuizQuestion.create!(lesson: item.lesson, source: item, direction: "ga_en", prompt: "madra", answer: "dog", distractors: [])
    QuizQuestion.create!(lesson: item.lesson, source: item, direction: "plural", prompt: "madra", answer: "dog-pl", distractors: [])
    assert_equal 1, WordLocator.new("dog").matches.sole.quiz_questions
  end

  test "finds grammar rules by title, text, or a section's label or text, earliest lesson first" do
    one = lessons(:one)
    by_title = GrammarRule.create!(lesson: one, number: 2, position: 2, title: "Lenition after mo")
    by_body = GrammarRule.create!(lesson: one, number: 3, position: 3, title: "Possessives", body: "<p>After <b>mo</b> the noun is lenited.</p>")
    by_section = GrammarRule.create!(lesson: one, number: 4, position: 4, title: "Prepositions")
    by_section.grammar_sections.create!(position: 1, label: "Examples", body: "<p>ag mo mháthair</p>")
    GrammarRule.create!(lesson: one, number: 5, position: 5, title: "Numbers", body: "<p>a haon, a dó</p>")

    assert_equal [ by_title, by_body, by_section ], WordLocator.new("mo").grammar_rules
    assert_equal [ by_section ], WordLocator.new("mháthair").grammar_rules
  end

  test "markup in a rule's text doesn't match" do
    GrammarRule.create!(lesson: lessons(:one), number: 2, position: 2, title: "Stress", body: "<p>A <strong>long</strong> vowel</p>")
    assert_empty WordLocator.new("strong").grammar_rules
    assert_equal 1, WordLocator.new("long vowel").grammar_rules.size
  end

  test "lists a rule once however many of its parts match, and says when there are more" do
    rule = GrammarRule.create!(lesson: lessons(:one), number: 2, position: 2, title: "The article an", body: "<p>an fear</p>")
    rule.grammar_sections.create!(position: 1, label: "an + noun", body: "<p>an bhean</p>")
    assert_equal [ rule ], WordLocator.new("an").grammar_rules

    (WordLocator::LIMIT + 1).times { |i| GrammarRule.create!(lesson: lessons(:one), number: 10 + i, position: 10 + i, title: "Verb class #{i}") }
    locator = WordLocator.new("verb class")
    assert_equal WordLocator::LIMIT, locator.grammar_rules.size
    assert locator.more_grammar_rules?
  end
end
