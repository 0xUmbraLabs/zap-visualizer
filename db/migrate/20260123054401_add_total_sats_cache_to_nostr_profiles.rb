class AddTotalSatsCacheToNostrProfiles < ActiveRecord::Migration[7.2]
  def change
    add_column :nostr_profiles, :total_sats_cache, :bigint
  end
end
