require "bech32"
require "net/http"
require "json"
require "ostruct"
require "uri"

# === FORCE MONKEY PATCH FOR PROXY SUPPORT ===
module Nostr
  class Client
    private
    def build_websocket_client(relay_url)
      options = { tls: { verify_peer: false } }
      proxy_url = ENV['http_proxy'] || ENV['HTTP_PROXY'] || ENV['https_proxy'] || ENV['HTTPS_PROXY'] || ENV['all_proxy'] || ENV['ALL_PROXY']

        if proxy_url
        uri = URI.parse(proxy_url)
        options[:proxy] = {
          origin: proxy_url,
          headers: { 
            "User-Agent" => "Ruby/NostrClient",
            "Proxy-Connection" => "keep-alive" 
          }
        }
        puts "[DEBUG] Proxy configured: #{proxy_url} for #{relay_url}"
      else
        puts "[DEBUG] No proxy found in environment"
      end

      Faye::WebSocket::Client.new(relay_url, [], options)
    end
  end
end
# ============================================

module NostrService
  class ZapFetcher
    RELAYS = [
      "wss://nos.lol",
      "wss://relay.damus.io",
      "wss://relay.primal.net",
      "wss://nostr.mom",
      "wss://relay.snort.social",
      "wss://nostr.wine",
      "wss://relay.rossabrams.com",
      "wss://offchain.pub",
      "wss://purplepag.es",
      "wss://relay.current.fyi"
    ].freeze

    TIMEOUT = 5

    def initialize(npub)
      @npub = npub
      @hex_key = decode_npub_to_hex(npub)
    end

    def call
      puts "[DEBUG] ZapFetcher#call for #{@npub} (hex: #{@hex_key})"
      return error_response("Invalid npub format") unless @hex_key

      profile = NostrProfile.find_by(pubkey: @hex_key)
      # If profile missing, stale, or incomplete (no name), try to fetch
      if profile.nil? || profile.stale? || profile.name.blank?
        puts "[DEBUG] Profile needs update. Attempting fetch..."
        fetch_from_relays
      end

      # Reload from DB
      db_profile = NostrProfile.find_by(pubkey: @hex_key)
      return error_response("Profile not found. Collector could not reach relays.") unless db_profile

      zaps = Zap.for_receiver(@hex_key).take(10)
      total_sats = db_profile.total_sats_cache.to_i > 0 ? db_profile.total_sats_cache : Zap.total_sats_for(@hex_key)

      {
        total_sats: total_sats,
        recent_zaps: zaps.map { |z|
          { id: z.event_id, amount_sats: z.amount_sats, sender: z.sender_pubkey, created_at: z.zapped_at, message: z.message }
        },
        profile: {
          name: db_profile.name || "Unknown Nostrich",
          picture: db_profile.picture,
          about: db_profile.about,
          lud16: db_profile.lud16,
          nip05: db_profile.nip05
        },
        relay_url: RELAYS.first,
        source: "REAL"
      }
    end

    alias_method :fetch, :call

    private

    def fetch_from_relays
      # 1. Fetch total stats from nostr.band API (HTTP is more reliable)
      all_time_total = fetch_total_stats_api(@hex_key)
      
      # 2. Try WebSocket relays sequentially without threads to avoid complexity
      got_profile = false
      RELAYS.take(2).each do |url|
        if fetch_from_single_relay(url)
          got_profile = true
          break
        end
      end

      # 3. Finalize profile state
      profile = NostrProfile.find_or_initialize_by(pubkey: @hex_key)
      profile.last_fetched_at = Time.now
      profile.total_sats_cache = all_time_total if all_time_total > 0
      profile.save!
    end

    def fetch_from_single_relay(url)
      puts "[DEBUG] Connecting to: #{url}"
      success = false
      
      # We need to run this in a thread to manage the EventMachine reactor
      t = Thread.new do
        if !EM.reactor_running?
          EM.run do
            connect_and_listen(url) do |result|
              success = result
              EM.stop_event_loop
            end
            
            # Safety timeout for the reactor
            EM.add_timer(TIMEOUT) do
              puts "[DEBUG] Timeout reached, stopping EM"
              EM.stop_event_loop
            end
          end
        else
          # EM is already running (e.g. in another thread/process), just connect
          connect_and_listen(url) do |result|
            success = result
          end
          sleep(TIMEOUT) # Wait for async callbacks since we can't stop the shared reactor
        end
      end
      
      t.join
      success
    end

    def connect_and_listen(url, &block)
      # Use raw Faye::WebSocket::Client like the diagnostic script
      # This bypasses the Nostr gem which seems to be swallowing events
      options = { tls: { verify_peer: false } }
      
      proxy_url = ENV['http_proxy'] || ENV['HTTP_PROXY'] || ENV['https_proxy'] || ENV['HTTPS_PROXY'] || ENV['all_proxy'] || ENV['ALL_PROXY']
      
      if proxy_url
        uri = URI.parse(proxy_url)
        options[:proxy] = {
          origin: proxy_url,
          headers: { 
            "User-Agent" => "Ruby/ZapVisualizer",
            "Proxy-Connection" => "keep-alive" 
          }
        }
        puts "[DEBUG] Proxy configured: #{proxy_url} for #{url}"
      end

      ws = Faye::WebSocket::Client.new(url, [], options)
      
      ws.on :open do |event|
        puts "[DEBUG] ✅ Connected to #{url}"
        puts "[DEBUG] Requesting profile and zaps for #{@hex_key}..."
        
        # Send REQ manually
        req = ["REQ", subscription_id, *filters(@hex_key)]
        ws.send(req.to_json)
      end

      ws.on :message do |event|
        msg = JSON.parse(event.data) rescue nil
        puts "[DEBUG] Received message from #{url}: #{msg.inspect[0..200]}"
        
        if msg.is_a?(Array) && msg[0] == "EVENT"
          puts "[DEBUG] EVENT kind: #{msg[2]["kind"]}"
          process_event(msg[2])
          block.call(true) if msg[2]["kind"] == 0
        end
      end
      
      ws.on :close do |event|
        puts "[DEBUG] Connection closed: #{event.code} #{event.reason}"
      end

      ws.on :error do |event|
        puts "[DEBUG] Error: #{event.inspect}"
      end
    end

    def fetch_total_stats_api(hex_key)
      url = URI("https://api.nostr.band/v0/stats/profile/#{hex_key}")
      response = Net::HTTP.get_response(url)
      return 0 unless response.is_a?(Net::HTTPSuccess)

      data = JSON.parse(response.body)
      msats = data.dig("stats", hex_key, "zaps_received", "msats") || 0
      msats / 1000
    rescue
      0
    end

    def filters(hex_key)
      since = (Time.now - 7.days).to_i  # Past 7 days
      [
        { kinds: [0], authors: [hex_key], limit: 1 },
        { kinds: [9735], "#p": [hex_key], since: since, limit: 100 }
      ]
    end

    def process_event(event_data)
      case event_data["kind"]
      when 0
        update_profile(event_data)
      when 9735
        save_zap(event_data)
      end
    end

    def update_profile(event_data)
      content = JSON.parse(event_data["content"]) rescue {}
      profile = NostrProfile.find_or_initialize_by(pubkey: @hex_key)
      profile.assign_attributes(
        name: content["name"] || content["display_name"],
        picture: content["picture"],
        about: content["about"],
        lud16: content["lud16"],
        nip05: content["nip05"]
      )
      profile.save!
      puts "[DEBUG] Updated profile for #{@hex_key}: #{profile.name}"
    end

    def save_zap(event_data)
      tags = event_data["tags"] || []
      amount_tag = tags.find { |t| t[0] == "amount" }
      amount_sats = (amount_tag ? amount_tag[1].to_i : 0) / 1000
      return if amount_sats <= 0

      sender = event_data["pubkey"]
      message = nil
      description_tag = tags.find { |t| t[0] == "description" }
      if description_tag && description_tag[1]
        begin
          zap_request = JSON.parse(description_tag[1])
          sender = zap_request["pubkey"] || sender
          message = zap_request["content"]
        rescue
        end
      end

      Zap.find_or_create_by!(event_id: event_data["id"]) do |z|
        z.amount_sats = amount_sats
        z.sender_pubkey = sender
        z.receiver_pubkey = @hex_key
        z.message = message
        z.zapped_at = Time.at(event_data["created_at"])
      end
    end

    def decode_npub_to_hex(npub)
      clean = npub.to_s.strip
      return nil if clean.blank?
      return clean if clean.match?(/^[0-9a-f]{64}$/)

      begin
        hrp, data = Bech32.decode(clean)
        return nil unless hrp == "npub"
        Bech32.convert_bits(data, 5, 8, false).pack("C*").unpack1("H*")
      rescue
        nil
      end
    end

    def subscription_id
      @subscription_id ||= SecureRandom.hex(8)
    end

    def error_response(msg)
      { total_sats: 0, recent_zaps: [], profile: {}, error: msg }
    end
  end
end
