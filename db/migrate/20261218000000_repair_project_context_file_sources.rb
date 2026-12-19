class RepairProjectContextFileSources < ActiveRecord::Migration[8.1]
  def up
    unless column_exists?(:projects, :context_file_sources)
      add_column :projects, :context_file_sources, :jsonb, null: false, default: []
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration, "Project context file sources must be retained"
  end
end
