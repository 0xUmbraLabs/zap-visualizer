class AddZapCountCacheToNostrProfiles < ActiveRecord::Migration[7.2]
  def change
    add_column :nostr_profiles, :zap_count_cache, :integer
  end
end
