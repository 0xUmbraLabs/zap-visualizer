class NostrProfile < ApplicationRecord
  validates :pubkey, presence: true, uniqueness: true

  def self.stale
    where("last_fetched_at IS NULL OR last_fetched_at < ?", 10.minutes.ago)
  end

  def stale?
    last_fetched_at.nil? || last_fetched_at < 10.minutes.ago
  end
end
