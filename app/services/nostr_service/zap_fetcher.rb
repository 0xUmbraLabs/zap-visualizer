require "bech32"
require "net/http"
require "json"
require "ostruct"

module NostrService
  class ZapFetcher
    RELAY_URL = "wss://relay.primal.net"
    TIMEOUT = 5

    def initialize(npub)
      @npub = npub
      @total_sats = 0
      @recent_zaps = []
      @profile = {}
    end

    def call
      if Rails.env.development? && ENV["MOCK_NOSTR"] == "true"
        return mock_data
      end

      hex_key = decode_npub_to_hex(@npub)
      return error_response("Invalid npub format") unless hex_key

      # 1. Meaningful Data: Fetch "All Time" total stats from nostr.band
      @total_sats = fetch_stats_from_api(hex_key)

      begin
        client = Nostr::Client.new
        relay = Nostr::Relay.new(url: RELAY_URL, name: "Primary")

        start_time = Time.now
        client.on(:open) do
          @relay_latency = ((Time.now - start_time) * 1000).round
          # 3. Method: filters: Update to fetch Kind 0 and Kind 9735 (tag #p)
          client.request([ "REQ", subscription_id, *filters(hex_key) ])
        end

        client.on(:message) do |msg|
          if msg.is_a?(Array) && msg[0] == "EVENT"
            process_event(msg[2])
          end
        end

        thread = Thread.new do
          begin
            client.connect(relay)
          rescue => e
            Rails.logger.error "❌ Connection Error: #{e.message}"
          end
        end

        sleep(TIMEOUT)
        thread.kill

        # 5. Output Structure: Return total_sats, recent_zaps, and profile
        {
          total_sats: @total_sats,
          recent_zaps: @recent_zaps.sort_by { |z| z[:created_at] }.reverse.take(10),
          profile: @profile,
          relay_latency: @relay_latency,
          relay_url: RELAY_URL
        }
      rescue => e
        Rails.logger.error("ZapFetch Error: #{e.message}")
        error_response("Debug Error: #{e.message}")
      end
    end

    # Maintain backward compatibility for existing controller calls
    alias_method :fetch, :call

    private

    def measure_latency(client)
      start_time = Time.now
      client.on(:open) do
        @relay_latency = ((Time.now - start_time) * 1000).round
      end
    end

    # 2. Method: fetch_stats_from_api
    def fetch_stats_from_api(hex_key)
      url = URI("https://api.nostr.band/v0/stats/profile/#{hex_key}")
      http = Net::HTTP.new(url.host, url.port)
      http.use_ssl = true
      http.open_timeout = 3
      http.read_timeout = 3

      request = Net::HTTP::Get.new(url)
      response = http.request(request)

      return 0 unless response.is_a?(Net::HTTPSuccess)

      data = JSON.parse(response.body)
      msats = data.dig("stats", hex_key, "zaps_received", "msats") || 0
      msats / 1000
    rescue => e
      Rails.logger.error "NostrBand API Error: #{e.message}"
      0
    end

    def filters(hex_key)
      [
        { kinds: [ 0 ], authors: [ hex_key ], limit: 1 },
        { kinds: [ 9735 ], "#p": [ hex_key ], limit: 100 }
      ]
    end

    # 4. Method: process_events
    def process_event(event_data)
      kind = event_data["kind"]
      case kind
      when 0
        parse_profile(event_data)
      when 9735
        zap_data = extract_zap_data(event_data)
        @recent_zaps << zap_data if zap_data[:amount_sats] > 0
      end
    end

    def parse_profile(event_data)
      begin
        content = JSON.parse(event_data["content"])
        @profile = {
          name: content["name"] || content["display_name"] || "Nostrich",
          picture: content["picture"],
          about: content["about"],
          lud16: content["lud16"],
          nip05: content["nip05"]
        }
      rescue => e
        Rails.logger.error "Profile Parse Error: #{e.message}"
      end
    end

    def extract_zap_data(event_data)
      tags = event_data["tags"] || []

      # Amount parsing
      amount_tag = tags.find { |t| t[0] == "amount" }
      amount_sats = (amount_tag ? amount_tag[1].to_i : 0) / 1000

      # 4. Real Sender Parsing: Extract from NIP-57 description tag
      sender = event_data["pubkey"]
      description_tag = tags.find { |t| t[0] == "description" }
      if description_tag && description_tag[1]
        begin
          zap_request = JSON.parse(description_tag[1])
          sender = zap_request["pubkey"]
        rescue
          # Keep fallback
        end
      end

      {
        id: event_data["id"],
        amount_sats: amount_sats,
        sender: sender,
        created_at: Time.at(event_data["created_at"])
      }
    end

    def decode_npub_to_hex(npub)
      clean = npub.to_s.strip
      return nil if clean.blank?
      return clean if clean.match?(/^[0-9a-f]{64}$/)

      begin
        hrp, data = Bech32.decode(clean)
        return nil unless hrp == "npub"

        Bech32.convert_bits(data, 5, 8, false).pack("C*").unpack1("H*")
      rescue => e
        Rails.logger.error("Bech32 Decode Error: #{e.message}")
        nil
      end
    end

    def subscription_id
      @subscription_id ||= SecureRandom.hex(8)
    end

    def error_response(msg)
      { total_sats: 0, recent_zaps: [], profile: {}, error: msg }
    end

    def mock_data
      {
        total_sats: 2450800,
        recent_zaps: Array.new(10) { |i|
          { id: i.to_s, amount_sats: rand(1000..100000), sender: "npub1mock#{i}", created_at: Time.now - i * 3600 }
        },
        profile: {
          name: "CyberUser_99",
          picture: "https://robohash.org/umbra.png?set=set4",
          about: "Nothing stops the train. Vires in Numeris.",
          lud16: "sats@primal.net",
          nip05: "nadir@zap.0xumbralabs.xyz"
        },
        relay_latency: rand(20..150)
      }
    end
  end
end
