# A narrow role for course designers: their MCP connector reaches only the
# course-design tools (#445). Adds a column only; no existing row changes.
class AddEditorToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :editor, :boolean, default: false, null: false
  end
end
