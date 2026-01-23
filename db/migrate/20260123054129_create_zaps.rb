class CreateZaps < ActiveRecord::Migration[7.2]
  def change
    create_table :zaps do |t|
      t.string :event_id, null: false
      t.bigint :amount_sats, null: false
      t.string :sender_pubkey, null: false
      t.string :receiver_pubkey, null: false
      t.text :message
      t.datetime :zapped_at, null: false

      t.timestamps
    end
    add_index :zaps, :event_id, unique: true
    add_index :zaps, :sender_pubkey
    add_index :zaps, :receiver_pubkey
    add_index :zaps, :zapped_at
  end
end
