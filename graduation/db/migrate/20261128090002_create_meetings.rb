class CreateMeetings < ActiveRecord::Migration[8.1]
  def change
    create_table :meetings do |t|
      t.string :title, null: false
      t.text :description
      t.date :held_on, null: false

      t.timestamps
    end
  end
end
