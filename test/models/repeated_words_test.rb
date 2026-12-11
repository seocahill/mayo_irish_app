require "test_helper"

class RepeatedWordsTest < ActiveSupport::TestCase
  setup do
    @one = lessons(:one)
    @two = Lesson.create!(number: 2, title: "Lesson Two", position: 2)
  end

  def word(lesson, irish, english, **attrs)
    lesson.vocabulary_items.create!(irish: irish, english: english, position: lesson.vocabulary_items.count + 1, **attrs)
  end

  test "no group when every word appears once" do
    assert_empty RepeatedWords.new.groups
    assert_equal({ words: 0, same_meaning: 0 }, RepeatedWords.new.totals)
  end

  test "groups a word across lessons ignoring case and spacing, in course order" do
    later = word(@two, " Madra ", "dog")

    group = RepeatedWords.new.groups.sole

    assert_equal [ vocabulary_items(:dog), later ], group.items
    assert_equal "madra", group.irish
    assert group.same_meaning?
    assert_not group.same_lesson?
  end

  test "matches a fada however it is encoded, but never a different spelling" do
    word(@one, "bád", "boat")
    word(@two, "bád", "boat")
    word(@two, "bad", "bad")

    group = RepeatedWords.new.groups.sole

    assert_equal 2, group.items.size
  end

  test "a capital after the first letter is kept, so an eclipsed word is not another word" do
    word(@one, "nAthair", "(eclipsed) father")
    word(@two, "nathair", "snake")
    word(@two, "Nathair", "snake")

    group = RepeatedWords.new.groups.sole

    assert_equal %w[nathair Nathair], group.items.map(&:irish)
  end

  test "the group is headed by the spelling in the first lesson, whatever order the rows come in" do
    later = word(@two, "Teach", "house")
    vocabulary_items(:house).update!(irish: " teach  ")

    assert_equal "teach", RepeatedWords.new.groups.sole.irish
    assert_equal vocabulary_items(:house), RepeatedWords.new.groups.sole.items.first
    assert_equal later, RepeatedWords.new.groups.sole.items.last
  end

  test "a word twice in one lesson is a group" do
    word(@one, "teach", "home")

    group = RepeatedWords.new.groups.sole

    assert group.same_lesson?
    assert_not group.same_meaning?
  end

  test "repeated meanings come first, then bigger groups" do
    word(@two, "ná", "nor")
    word(@two, "ná", "(imperative particle)")
    word(@one, "ná", "than")
    word(@two, "uisce", "Water")

    groups = RepeatedWords.new.groups

    assert_equal %w[uisce ná], groups.map(&:irish)
    assert_equal({ words: 2, same_meaning: 1 }, RepeatedWords.new.totals)
  end

  test "lists the noun details the word lists disagree on, ignoring gaps and non-nouns" do
    vocabulary_items(:dog).update!(part_of_speech: "noun", gender: "m", plural: "madraí", genitive: "")
    word(@two, "madra", "dog", part_of_speech: "noun", gender: "f", plural: "madraí", genitive: "madra")
    word(@two, "madra", "dog (verb?)", part_of_speech: "verb", plural: "other")

    assert_equal [ :gender ], RepeatedWords.new.groups.sole.disagreements
  end

  test "elsewhere lists each word's other lessons among those given, one per lesson, in course order" do
    three = Lesson.create!(number: 3, title: "Three", position: 0)
    word(@two, "madra", "dog")
    word(@two, "madra", "hound")
    word(three, "Madra ", "dog")
    word(@two, "teacha", "houses")

    found = RepeatedWords.elsewhere(@one.vocabulary_items, lessons: Lesson.all)

    assert_equal({ vocabulary_items(:dog).id => [ three, @two ] }, found)
    assert_equal({ vocabulary_items(:dog).id => [ @two ] }, RepeatedWords.elsewhere(@one.vocabulary_items, lessons: Lesson.where(id: @two)))
    assert_equal({}, RepeatedWords.elsewhere([], lessons: Lesson.all))
  end
end
