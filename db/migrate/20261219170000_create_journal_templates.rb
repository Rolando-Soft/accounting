class CreateJournalTemplates < ActiveRecord::Migration[8.0]
  def change
    create_table :journal_templates do |t|
      t.references :workspace, null: false, foreign_key: true
      t.string :name, null: false
      t.string :payee
      t.string :description
      t.timestamps
    end
    add_index :journal_templates, [ :workspace_id, :name ], unique: true

    create_table :journal_template_lines do |t|
      t.references :journal_template, null: false, foreign_key: { on_delete: :cascade }
      t.references :account, null: false, foreign_key: { on_delete: :restrict }
      t.references :project, null: true, foreign_key: { on_delete: :restrict }
      t.integer :entry_type, null: false
      t.decimal :amount, precision: 19, scale: 4
      t.string :description
      t.integer :position, null: false, default: 0
      t.timestamps
    end
    add_check_constraint :journal_template_lines, "entry_type IN (0, 1)", name: "journal_template_lines_entry_type_valid"
    add_check_constraint :journal_template_lines, "amount IS NULL OR amount > 0", name: "journal_template_lines_amount_positive"
  end
end
