# How long the learner said they have each day (5, 10 or 20 minutes), so Today
# sizes their path the same way next time. Nullable: nil means "show
# everything", which is what every existing learner sees now, so no row changes.
class AddDailyMinutesToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :daily_minutes, :integer
  end
end
