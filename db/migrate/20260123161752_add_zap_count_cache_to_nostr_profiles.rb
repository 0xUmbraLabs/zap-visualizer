class AddZapCountCacheToNostrProfiles < ActiveRecord::Migration[7.2]
  def change
    unless column_exists?(:nostr_profiles, :zap_count_cache)
      add_column :nostr_profiles, :zap_count_cache, :integer
    end
  end
end
