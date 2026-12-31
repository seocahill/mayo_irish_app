require "test_helper"

class CanDoTest < ActiveSupport::TestCase
  def strand(key, value, reached)
    Milestones::Strand.new(key: key, value: value, reached: reached, next_step: nil)
  end

  def keys_and_counts(lines) = lines.map { |line| [ line.key, line.count ] }

  test "a learner who has reached no first step has nothing to say yet" do
    strands = [ strand(:words, 4, nil), strand(:followed, 0, nil), strand(:conversation, 0, nil),
                strand(:speaking, 2, nil), strand(:grammar, 0, nil) ]

    assert_empty CanDo.new(strands).lines
  end

  test "one line per skill, from the strongest strand reached, with the step its milestone shows" do
    strands = [ strand(:words, 240, 100), strand(:phrases, 30, 25), strand(:understood, 12, 10),
                strand(:followed, 4, 3), strand(:conversation, 4, 3), strand(:speaking, 70, 60), strand(:grammar, 0, nil),
                strand(:genders, 40, 25), strand(:noun_forms, 7, 5) ]

    lines = CanDo.new(strands).lines

    assert_equal %i[listening speaking vocabulary grammar], lines.map(&:skill)
    assert_equal [ [ :followed, 3 ], [ :conversation, 3 ], [ :words, 100 ], [ :genders, 25 ] ], keys_and_counts(lines)
  end

  test "a weaker strand speaks for a skill until the stronger one's first step is reached" do
    strands = [ strand(:followed, 0, nil), strand(:understood, 6, 5), strand(:conversation, 0, nil), strand(:speaking, 20, 15),
                strand(:words, 8, nil), strand(:phrases, 5, 5), strand(:grammar, 0, nil), strand(:genders, 0, nil), strand(:noun_forms, 6, 5) ]

    assert_equal [ [ :understood, 5 ], [ :speaking, 15 ], [ :phrases, 5 ], [ :noun_forms, 5 ] ], keys_and_counts(CanDo.new(strands).lines)
  end

  test "a skill whose strands are not offered is left out" do
    assert_equal [ :vocabulary ], CanDo.new([ strand(:words, 12, 10) ]).lines.map(&:skill)
  end

  test "each line uses the step its own milestone on Today has reached" do
    user = users(:two)
    chat = user.chat_sessions.create!(lesson: lessons(:one), kind: :conversation)
    8.times { chat.chat_messages.create!(role: "user", content: "a", spoken_seconds: 30) }
    strands = Milestones.new(user, known_words: 37).strands

    CanDo.new(strands).lines.each do |line|
      assert_equal strands.find { |s| s.key == line.key }.reached, line.count, line.key
    end
    assert_equal [ [ :conversation, 3 ], [ :words, 25 ] ], keys_and_counts(CanDo.new(strands).lines)
  end

  test "every line has English wording for one and many, with the number in it" do
    CanDo::SKILLS.each do |skill, keys|
      assert I18n.exists?("can_do.skills.#{skill}")
      keys.each do |key|
        assert_match(/\A[A-Z]/, I18n.t("can_do.lines.#{key}", count: 1))
        assert_match(/12/, I18n.t("can_do.lines.#{key}", count: 12))
      end
    end
  end

  test "lines whose items are listed on a page link there, and the others have no link" do
    pages = CanDo::SKILLS.values.flatten.index_with { |key| CanDo::Line.new(skill: :any, key: key, count: 1).evidence }

    assert_equal({ followed: :listens, understood: :listens, conversation: :speaking, speaking: :speaking, words: :words, phrases: :phrases,
                   grammar: :grammar, genders: :words, noun_forms: :words }, pages)
    pages.values.compact.uniq.each { |page| assert I18n.exists?("can_do.evidence.#{page}"), page }
  end
end
