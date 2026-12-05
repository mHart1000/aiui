class AddProjectContextFiles < ActiveRecord::Migration[8.1]
  def change
    add_column :projects, :context_file_sources, :jsonb, null: false, default: []
    add_column :messages, :project_sources, :jsonb, null: false, default: []
  end
end
