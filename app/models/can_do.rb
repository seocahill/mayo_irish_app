# What the learner can now do with the language, one line per skill, in plain
# words. Built only from the milestone strands Today already counts, and using
# the step each one has reached (the number its milestone line shows), so every
# line matches the ladder below it and never claims more. A skill shows once a
# first step is reached; there are no levels, scores or estimates. Speaking
# prefers the longest single conversation and falls back to minutes spoken in
# all (the tutor or recording yourself).
class CanDo
  # Per skill, the strands that can speak for it, strongest first: the first
  # one whose first step is reached gives the line.
  SKILLS = {
    listening: %i[followed understood],
    speaking: %i[conversation speaking],
    vocabulary: %i[words phrases],
    grammar: %i[grammar genders noun_forms]
  }.freeze

  # The page that lists, item by item, what a line counts, so the learner can
  # check it: the conversations followed and phrases made out on Your
  # listening, each word (with its gender, plural and genitive) on Your words,
  # each phrase on Your phrases, each lesson whose grammar was used on Your
  # grammar, the longest conversation and minutes spoken in all on Your
  # speaking.
  EVIDENCE = {
    followed: :listens, understood: :listens,
    conversation: :speaking, speaking: :speaking,
    words: :words, genders: :words, noun_forms: :words,
    phrases: :phrases, grammar: :grammar
  }.freeze

  Line = Data.define(:skill, :key, :count) do
    def evidence = EVIDENCE[key]
  end

  def initialize(strands)
    @strands = strands.index_by(&:key)
  end

  def lines
    SKILLS.filter_map do |skill, keys|
      strand = keys.filter_map { |key| @strands[key] }.find(&:reached)
      Line.new(skill: skill, key: strand.key, count: strand.reached) if strand
    end
  end
end
