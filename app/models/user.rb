class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :chat_sessions, dependent: :destroy
  has_many :native_questions, dependent: :destroy
  has_many :listens, dependent: :destroy
  has_many :listening_times, dependent: :destroy
  has_many :listening_days, dependent: :destroy
  has_many :speaking_days, dependent: :destroy
  has_many :section_progresses, dependent: :destroy
  has_many :quiz_reviews, dependent: :destroy
  has_many :review_logs, dependent: :destroy
  has_many :lesson_visits, dependent: :destroy
  has_many :invitations, foreign_key: :inviter_id, inverse_of: :inviter, dependent: :destroy

  # Where the learner is from sets which Mayo dialect they hear first. The
  # regions mirror Abairt's Location dialect regions.
  enum :dialect_region, { erris: "erris", achill: "achill", tourmakeady: "tourmakeady",
                          east_mayo: "east_mayo", other: "other" },
       prefix: :region, validate: { allow_nil: true }

  # Where the learner is starting from; shapes the first-run experience.
  enum :door, { beginner: "beginner", school_irish: "school_irish",
                speaks_irish: "speaks_irish", family: "family" },
       prefix: :door, validate: { allow_nil: true }

  validates :place, :dialect_region, :door, presence: true, on: :onboarding

  normalizes :place, with: ->(p) { p.strip }
  normalizes :email_address, with: ->(e) { e.strip.downcase }

  scope :pending_approval, -> { where(approved: false) }

  def onboarded?
    onboarded_at.present?
  end

  def complete_onboarding(attributes)
    assign_attributes(attributes)
    self.onboarded_at = Time.current
    save(context: :onboarding)
  end

  def approved?
    approved
  end

  # Notes from WhatsNew this learner hasn't read yet, newest first.
  def whats_new_unseen
    WhatsNew.current.unseen_for(self)
  end

  # Records that the learner has read the notes up to this id. It never moves
  # back, so a stale page or a repeated tap can't bring a note back.
  def mark_whats_new_seen(through)
    through = through.to_i
    update_column(:whats_new_seen_id, through) if through > whats_new_seen_id.to_i
  end

  def approve!
    update!(approved: true)
  end

  def admin?
    admin
  end

  # Editors are course designers: their chat-app connector reaches the
  # course-design tools only (Mcp::Server::EDITOR_TOOLS). Admins reach those
  # and everything else.
  def editor?
    editor
  end

  # Who may open the Course design page, its read-only reports, draft
  # lessons and the editors' part of the guide (#455). An editor must also
  # have been let into the beta, as for the connector.
  def course_designer?
    admin? || (editor? && approved?)
  end

  # Who may authorize and use the chat-app connector. An editor must also have
  # been let into the beta.
  def mcp_access?
    admin? || (editor? && approved?)
  end
end
