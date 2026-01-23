class CreateNostrProfiles < ActiveRecord::Migration[7.2]
  def change
    create_table :nostr_profiles do |t|
      t.string :pubkey, null: false
      t.string :name
      t.text :about
      t.string :picture
      t.string :lud16
      t.string :nip05
      t.datetime :last_fetched_at

      t.timestamps
    end
    add_index :nostr_profiles, :pubkey, unique: true
  end
end
