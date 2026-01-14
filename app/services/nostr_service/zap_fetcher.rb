require "bech32"
require "net/http"
require "json"
require "ostruct"

module NostrService
  class ZapFetcher
    RELAY_URL = "wss://relay.primal.net"
    TIMEOUT = 3 # seconds

    def initialize(npub)
      @npub = npub
    end

    def fetch
      if Rails.env.development? && ENV["MOCK_NOSTR"] == "true"
        return { total_sats: 884800, recent_zaps: [ { id: "1", amount_sats: 1000, sender: "mock_user", created_at: Time.now } ] }
      end

      hex_key = decode_npub_to_hex(@npub)
      return error_response("Invalid npub format") unless hex_key

      begin
        client = Nostr::Client.new

        relay = Nostr::Relay.new(url: RELAY_URL, name: "Primary")
        client.relays << relay

        client.on(:open) do
          puts "✅ Connected to Relay: #{RELAY_URL}"
          client.request([ "REQ", subscription_id, filter ])
        end

        client.on(:message) do |msg|
          event = msg

          if msg.is_a?(Array) && msg[0] == "EVENT"
             event_data = msg[2]
             event = OpenStruct.new(event_data)

             if event.kind == 9735
               puts "⚡ GOT ZAP EVENT: #{event.id} | Tags: #{event.tags}"
             end

             event.kind = event_data["kind"] || event_data[:kind]
             event.tags = event_data["tags"] || event_data[:tags]
             event.id = event_data["id"] || event_data[:id]
             event.pubkey = event_data["pubkey"] || event_data[:pubkey]
             event.created_at = event_data["created_at"] || event_data[:created_at]
          end

          if event && event.respond_to?(:kind) && event.kind == 9735
            zap_data = extract_zap_data(event)
            if zap_data[:amount_sats] > 0
              @total_sats ||= 0
              @total_sats += zap_data[:amount_sats]
              @recent_zaps ||= []
              @recent_zaps << zap_data
            end
          end
        end

        thread = Thread.new do
          begin
            client.connect
          rescue => e
            puts "❌ Connection Error: #{e.message}"
          end
        end

        sleep(TIMEOUT)

        thread.kill

        {
          total_sats: @total_sats || 0,
          recent_zaps: (@recent_zaps || []).take(10)
        }
      rescue => e
        Rails.logger.error("ZapFetch Error: #{e.message}")
        puts e.backtrace.join("\n")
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
      else
        puts "⚠️ Found Zap without amount tag! ID: #{event.id}"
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
        limit: 10
      )
    end

    def error_response(msg)
      { total_sats: 0, recent_zaps: [], error: msg }
    end
  end
end
