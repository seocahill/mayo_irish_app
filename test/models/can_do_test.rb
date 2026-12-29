require "test_helper"

class CanDoTest < ActiveSupport::TestCase
  Strand = Milestones::Strand

  def strand(key, value, reached)
    Strand.new(key: key, value: value, reached: reached, next_step: nil)
  end

  test "a learner who has reached no first step has nothing to say yet" do
    strands = [ strand(:words, 4, nil), strand(:followed, 0, nil), strand(:conversation, 0, nil), strand(:grammar, 0, nil) ]

    assert_empty CanDo.new(strands).lines
  end

  test "one line per skill, from the strongest strand reached, with the learner's own number" do
    strands = [ strand(:words, 240, 100), strand(:phrases, 30, 25), strand(:understood, 12, 10),
                strand(:followed, 3, 3), strand(:conversation, 4, 3), strand(:grammar, 0, nil),
                strand(:genders, 40, 25), strand(:noun_forms, 7, 5) ]

    lines = CanDo.new(strands).lines

    assert_equal %i[listening speaking vocabulary grammar], lines.map(&:skill)
    assert_equal [ [ :followed, 3 ], [ :conversation, 4 ], [ :words, 240 ], [ :genders, 40 ] ], lines.map { [ it.key, it.count ] }
  end

  test "a weaker strand speaks for a skill until the stronger one's first step is reached" do
    lines = CanDo.new([ strand(:followed, 0, nil), strand(:understood, 6, 5), strand(:words, 8, nil), strand(:phrases, 5, 5) ]).lines

    assert_equal [ [ :understood, 6 ], [ :phrases, 5 ] ], lines.map { [ it.key, it.count ] }
  end

  test "a skill whose strands are not offered is left out" do
    assert_equal [ :vocabulary ], CanDo.new([ strand(:words, 12, 10) ]).lines.map(&:skill)
  end

  test "each line uses the same number as its milestone on Today" do
    user = users(:two)
    chat = user.chat_sessions.create!(lesson: lessons(:one), kind: :conversation)
    6.times { chat.chat_messages.create!(role: "user", content: "a", spoken_seconds: 30) }
    milestones = Milestones.new(user, known_words: 37)

    lines = CanDo.new(milestones.strands).lines.index_by(&:key)

    assert_equal milestones.strands.find { it.key == :words }.value, lines[:words].count
    assert_equal milestones.strands.find { it.key == :conversation }.value, lines[:conversation].count
  end

  test "every line has English wording for one and many, with no Irish needed" do
    CanDo::SKILLS.each do |skill, keys|
      assert I18n.exists?("can_do.skills.#{skill}")
      keys.each do |key|
        assert_match(/\A[A-Z]/, I18n.t("can_do.lines.#{key}", count: 1))
        assert_match(/12/, I18n.t("can_do.lines.#{key}", count: 12)) unless key == :followed
      end
    end
  end
end
