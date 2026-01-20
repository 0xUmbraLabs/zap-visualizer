require "bech32"
require "net/http"
require "json"
require "ostruct"

module NostrService
  class ZapFetcher
    RELAY_URL = "wss://relay.primal.net"
    TIMEOUT = 5 # Increased for better data gathering

    def initialize(npub)
      @npub = npub
      @total_sats = 0
      @recent_zaps = []
    end

    def fetch
      if Rails.env.development? && ENV["MOCK_NOSTR"] == "true"
        return {
          total_sats: 2450800,
          recent_zaps: [
            { id: "1", amount_sats: 50000, sender: "npub1...mock1", created_at: Time.now - 3600 },
            { id: "2", amount_sats: 21000, sender: "npub1...mock2", created_at: Time.now - 7200 },
            { id: "3", amount_sats: 8888, sender: "npub1...mock3", created_at: Time.now - 10800 },
            { id: "4", amount_sats: 100000, sender: "npub1...mock4", created_at: Time.now - 14400 },
            { id: "5", amount_sats: 5000, sender: "npub1...mock5", created_at: Time.now - 18000 },
            { id: "6", amount_sats: 25000, sender: "npub1...mock6", created_at: Time.now - 21600 },
            { id: "7", amount_sats: 15000, sender: "npub1...mock7", created_at: Time.now - 25200 },
            { id: "8", amount_sats: 4200, sender: "npub1...mock8", created_at: Time.now - 28800 },
            { id: "9", amount_sats: 30000, sender: "npub1...mock9", created_at: Time.now - 32400 },
            { id: "10", amount_sats: 77000, sender: "npub1...mock10", created_at: Time.now - 36000 }
          ],
          profile: {
            name: "CyberUser_99",
            picture: "https://robohash.org/umbra.png?set=set4",
            about: "Nothing stops the train. Vires in Numeris.",
            lud16: "sats@primal.net"
          }
        }
      end

      hex_key = decode_npub_to_hex(@npub)
      return error_response("Invalid npub format") unless hex_key

      begin
        client = Nostr::Client.new

        relay = Nostr::Relay.new(url: RELAY_URL, name: "Primary")
        client.relays << relay

        client.on(:open) do
          # Request 1: Recent Zaps
          client.request([ "REQ", subscription_id, filter ])
          
          # Request 2: User Stats (Total Zaps/Sats) from Primal Cache
          stats_req = [
            "REQ", 
            "stats_#{subscription_id}", 
            {
              "cache" => [
                "user_profile",
                { "pubkey" => hex_key }
              ]
            }
          ]
          client.request(stats_req)
        end

        client.on(:message) do |msg|
          if msg.is_a?(Array) && msg[0] == "EVENT"
             event_data = msg[2]
             event = OpenStruct.new(event_data)

             event.kind = event_data["kind"] || event_data[:kind]
             event.tags = event_data["tags"] || event_data[:tags]
             event.id = event_data["id"] || event_data[:id]
             event.pubkey = event_data["pubkey"] || event_data[:pubkey]
             event.created_at = event_data["created_at"] || event_data[:created_at]
             content = event_data["content"] || event_data[:content]

             # Kind 9735: Zap Receipt
             if event.kind == 9735
               zap_data = extract_zap_data(event)
               if zap_data[:amount_sats] > 0
                 # We don't sum here anymore for total, just for recent list
                 @recent_zaps << zap_data
               end
             end

             # Kind 10000105: Primal User Stats
             if event.kind == 10000105
                begin
                  stats = JSON.parse(content)
                  # Primal returns total_satszapped
                  if stats["total_satszapped"]
                    @total_sats = stats["total_satszapped"].to_i
                  end
                rescue => e
                  Rails.logger.error "Stats Parse Error: #{e.message}"
                end
             end
          end
        end

        thread = Thread.new do
          begin
            client.connect
          rescue => e
            Rails.logger.error "❌ Connection Error: #{e.message}"
          end
        end

        sleep(TIMEOUT)

        thread.kill

        # Fallback if Primal stats didn't return
        if @total_sats == 0 && @recent_zaps.any?
           @total_sats = @recent_zaps.sum { |z| z[:amount_sats] }
        end

        {
          total_sats: @total_sats,
          recent_zaps: @recent_zaps.sort_by { |z| z[:created_at] }.reverse.take(10)
        }
      rescue => e
        Rails.logger.error("ZapFetch Error: #{e.message}")
        error_response("Debug Error: #{e.message}")
      end
    end

    private

    def decode_npub_to_hex(npub)
      clean = npub.to_s.strip
      return nil if clean.blank?
      return clean if clean.match?(/^[0-9a-f]{64}$/)

      begin
        hrp, data = Bech32.decode(clean)
        return nil unless hrp == "npub"

        hex = Bech32.convert_bits(data, 5, 8, false).pack("C*").unpack1("H*")
        hex
      rescue => e
        Rails.logger.error("Bech32 Decode Error: #{e.message}")
        nil
      end
    end

    def extract_zap_data(event)
      tags = event.tags || []

      amount_tag = tags.find { |t| t[0] == "amount" }

      amount_msats = 0
      if amount_tag
        amount_msats = amount_tag[1].to_i
      end

      amount_sats = amount_msats / 1000

      {
        id: event.id,
        amount_sats: amount_sats,
        sender: event.pubkey,
        created_at: Time.at(event.created_at)
      }
    end

    def subscription_id
      @subscription_id ||= SecureRandom.hex(8)
    end

    def filter
      @filter ||= Nostr::Filter.new(
        kinds: [ 9735 ],
        authors: [ decode_npub_to_hex(@npub) ],
        limit: 100 # Increased limit to get more history
      )
    end

    def error_response(msg)
      { total_sats: 0, recent_zaps: [], error: msg }
    end
  end
end
