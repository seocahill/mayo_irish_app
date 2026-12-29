# What the learner can now do with the language, one line per skill, in plain
# words. Built only from the milestone strands Today already counts (the same
# numbers, the same sources), so every line can be traced to Your words, Your
# listening or Your weeks. A skill shows once its first milestone step is
# reached; there are no levels, scores or estimates.
class CanDo
  # Per skill, the strands that can speak for it, strongest first: the first
  # one whose first step is reached gives the line.
  SKILLS = {
    listening: %i[followed understood],
    speaking: %i[conversation],
    vocabulary: %i[words phrases],
    grammar: %i[grammar genders noun_forms]
  }.freeze

  Line = Data.define(:skill, :key, :count)

  def initialize(strands)
    @strands = strands.index_by(&:key)
  end

  def lines
    SKILLS.filter_map do |skill, keys|
      strand = keys.filter_map { |key| @strands[key] }.find(&:reached)
      Line.new(skill: skill, key: strand.key, count: strand.value) if strand
    end
  end
end
