class Zap < ApplicationRecord
  validates :event_id, presence: true, uniqueness: true
  validates :amount_sats, presence: true
  validates :sender_pubkey, presence: true
  validates :receiver_pubkey, presence: true
  validates :zapped_at, presence: true

  def self.for_receiver(pubkey)
    where(receiver_pubkey: pubkey).order(zapped_at: :desc)
  end

  def self.total_sats_for(pubkey)
    where(receiver_pubkey: pubkey).sum(:amount_sats)
  end
end
