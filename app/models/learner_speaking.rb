# How much Irish a learner has spoken and where, so the speaking lines under
# "What you can do" on Today can be checked: minutes spoken in all (as
# SpokenTime counts them), split into the tutor and recording yourself, and
# each lesson chat with spoken turns, newest first, with the minutes of the
# learner's own speech in it. The longest is marked, as
# Milestones#longest_conversation_minutes counts it. A chat in a lesson the
# learner can no longer open is listed without its lesson. Read-only.
class LearnerSpeaking
  Chat = Data.define(:session, :lesson, :seconds, :last_spoken_at, :longest) do
    def minutes = seconds.fdiv(60).round
  end

  def initialize(user)
    @user = user
  end

  def minutes = @minutes ||= SpokenTime.new(@user).minutes
  # The two parts add up to the total: the tutor's share is rounded, and
  # recording yourself is the rest.
  def tutor_minutes = [ in_minutes(chat_seconds.values.sum), minutes ].min
  def recording_minutes = minutes - tutor_minutes
  def any? = chat_seconds.any? || @user.speaking_days.where(seconds: 1..).exists?

  def chats
    @chats ||= begin
      longest_id = chat_seconds.max_by { |id, seconds| [ seconds, id ] }&.first
      last = ChatMessage.spoken_by(@user).group("chat_messages.chat_session_id").maximum(:created_at)
      visible = Lesson.visible_to(@user).where(id: sessions.map(&:lesson_id)).index_by(&:id)
      sessions.map do |session|
        Chat.new(session: session, lesson: visible[session.lesson_id], seconds: chat_seconds[session.id],
                 last_spoken_at: last[session.id], longest: session.id == longest_id)
      end.sort_by { |chat| [ chat.last_spoken_at, chat.session.id ] }.reverse
    end
  end

  private

  def chat_seconds
    @chat_seconds ||= ChatMessage.spoken_by(@user).group("chat_messages.chat_session_id").sum(:spoken_seconds)
  end

  def sessions = @sessions ||= @user.chat_sessions.where(id: chat_seconds.keys).to_a

  def in_minutes(seconds) = seconds.fdiv(60).round
end
