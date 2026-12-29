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

  # The page where the learner can see each line's evidence for themselves.
  EVIDENCE = {
    followed: :listens, understood: :listens,
    conversation: :weeks, speaking: :weeks,
    words: :words, genders: :words, noun_forms: :words,
    phrases: :phrases,
    grammar: :lessons
  }.freeze

  Line = Data.define(:skill, :key, :count) do
    def evidence = EVIDENCE.fetch(key)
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
