require "faye/websocket"
require "eventmachine"
require "json"
require "bech32"
require "securerandom"

module NostrService
  class ZapFetcher
    # Strategy: 
    # 1. Primal Cache (wss): Dedicated for Kind 10000105 (Stats) - FAST
    # 2. General (wss): Dedicated for Kind 0 (Profile) and Kind 9735 (Zaps)
    
    PRIMAL_STATS_RELAY = "wss://cache2.primal.net/v1"
    GENERAL_RELAYS = ["wss://nos.lol", "wss://relay.damus.io"]
    
    TIMEOUT = 8

    def initialize(npub)
      @npub = npub
      @hex_key = decode_npub_to_hex(npub)
    end

    def call
      return error_response("Invalid npub format") unless @hex_key

      profile = NostrProfile.find_by(pubkey: @hex_key)
      
      needs_update = profile.nil? || 
                     profile.stale? || 
                     profile.name.blank? || 
                     profile.total_sats_cache.to_i <= 0
                     
      if !needs_update
        return build_response_from_db(profile)
      end

      @fetched_data = {
        total_sats: 0,
        zap_count: 0,
        recent_zaps: [],
        profile: {},
        stats_found: false,
        profile_found: false
      }

      run_fetch_loop
      save_to_db

      final_profile = NostrProfile.find_by(pubkey: @hex_key)
      build_final_response(final_profile)
    end

    private

    def run_fetch_loop
      EM.run do
        ws_stats = build_client(PRIMAL_STATS_RELAY)
        ws_stats.on :open do
          ws_stats.send(["REQ", "stats_sub", { cache: ["user_profile", { pubkey: @hex_key }] }].to_json)
        end

        ws_stats.on :message do |event|
          msg = JSON.parse(event.data) rescue nil
          if msg && msg[0] == "EVENT"
            if msg[2]["kind"] == 10000105
              process_stats_event(msg[2])
            elsif msg[2]["kind"] == 0
              process_profile_event(msg[2])
            end
          end
        end

        target_relay = GENERAL_RELAYS.sample
        ws_gen = build_client(target_relay)
        ws_gen.on :open do
          ws_gen.send(["REQ", "g_prof", { "authors": [@hex_key], "kinds": [0], "limit": 1 }].to_json)
          ws_gen.send(["REQ", "g_zaps", { "#p": [@hex_key], "kinds": [9735], "limit": 50 }].to_json)
        end

        ws_gen.on :message do |event|
          msg = JSON.parse(event.data) rescue nil
          if msg && msg[0] == "EVENT"
            case msg[2]["kind"]
            when 0 then process_profile_event(msg[2])
            when 9735 then process_zap_event(msg[2])
            end
          end
        end

        EM.add_timer(TIMEOUT) do
          ws_stats.close rescue nil
          ws_gen.close rescue nil
          EM.stop
        end
      end
    rescue
    end

    def build_client(url)
      options = { tls: { verify_peer: false } }
      proxy_url = ENV['http_proxy'] || ENV['HTTP_PROXY'] || ENV['all_proxy']
      if proxy_url
        uri = URI.parse(proxy_url)
        options[:proxy] = {
          origin: proxy_url,
          headers: { "User-Agent" => "Mozilla/5.0 (NostrClient)" }
        }
      end
      Faye::WebSocket::Client.new(url, [], options)
    end

    def process_stats_event(ev)
      begin
        content = JSON.parse(ev["content"])
        total_sats = 0
        total_count = 0
        
        if content["zaps_received"].is_a?(Hash)
          total_sats = (content.dig("zaps_received", "msats") || 0).to_i / 1000
          total_count = (content.dig("zaps_received", "count") || 0).to_i
        elsif content["total_satszapped"]
          total_sats = content["total_satszapped"].to_i
          total_count = content["total_zap_count"].to_i
        elsif content["sats_zapped"] || content["satszapped"]
          total_sats = (content["sats_zapped"] || content["satszapped"]).to_i
          total_count = (content["zap_count"] || content["zaps_received"] || 0).to_i
        end
        
        @fetched_data[:total_sats] = total_sats
        @fetched_data[:zap_count] = total_count
        @fetched_data[:stats_found] = true
      rescue
      end
    end

    def process_profile_event(ev)
      begin
        content = JSON.parse(ev["content"])
        @fetched_data[:profile] = {
          name: content["name"] || content["display_name"],
          picture: content["picture"],
          about: content["about"],
          lud16: content["lud16"],
          nip05: content["nip05"]
        }
        @fetched_data[:profile_found] = true
      rescue
      end
    end

      puts "[DEBUG] Fetching fresh data via WebSocket..."
      
      @fetched_data = {
        total_sats: 0,
        zap_count: 0,
        recent_zaps: [],
        profile: {},
        stats_found: false,
        profile_found: false
      }

      run_fetch_loop

      # Save to DB
      save_to_db

      # Reload and Return
      final_profile = NostrProfile.find_by(pubkey: @hex_key)
      build_final_response(final_profile)
    end

    private

    def run_fetch_loop
      EM.run do
        # --- Channel A: Primal Stats Channel ---
        ws_stats = build_client(PRIMAL_STATS_RELAY)
        ws_stats.on :open do
          puts "⚡ Connected to Stats: #{PRIMAL_STATS_RELAY}"
          # Standard Primal Cache Query for User Profile (includes stats)
          ws_stats.send(["REQ", "stats_sub", { cache: ["user_profile", { pubkey: @hex_key }] }].to_json)
        end

        ws_stats.on :message do |event|
          msg = JSON.parse(event.data) rescue nil
          if msg && msg[0] == "EVENT"
            if msg[2]["kind"] == 10000105
              process_stats_event(msg[2])
            elsif msg[2]["kind"] == 0
              process_profile_event(msg[2])
            end
          end
        end

        # --- Channel B: General Relay (Profile & Zaps) ---
        target_relay = GENERAL_RELAYS.sample
        ws_gen = build_client(target_relay)
        ws_gen.on :open do
          puts "🌊 Connected to General: #{target_relay}"
          ws_gen.send(["REQ", "g_prof", { "authors": [@hex_key], "kinds": [0], "limit": 1 }].to_json)
          ws_gen.send(["REQ", "g_zaps", { "#p": [@hex_key], "kinds": [9735], "limit": 50 }].to_json)
        end

        ws_gen.on :message do |event|
          msg = JSON.parse(event.data) rescue nil
          if msg && msg[0] == "EVENT"
            case msg[2]["kind"]
            when 0 then process_profile_event(msg[2])
            when 9735 then process_zap_event(msg[2])
            end
          end
        end

        EM.add_timer(TIMEOUT) do
          puts "⏰ Timeout reached. Stopping EM."
          ws_stats.close rescue nil
          ws_gen.close rescue nil
          EM.stop
        end
      end
    rescue => e
      puts "💥 WebSocket Error: #{e.message}"
    end

    def build_client(url)
      options = { tls: { verify_peer: false } }
      proxy_url = ENV['http_proxy'] || ENV['HTTP_PROXY'] || ENV['all_proxy']
      if proxy_url
        uri = URI.parse(proxy_url)
        options[:proxy] = {
          origin: proxy_url,
          headers: { "User-Agent" => "Mozilla/5.0 (NostrClient)" }
        }
      end
      Faye::WebSocket::Client.new(url, [], options)
    end

    def process_stats_event(ev)
      begin
        content = JSON.parse(ev["content"])
        puts "[DEBUG] Stats Raw Content: #{content.inspect}"
        
        # Comprehensive parsing for various stats formats
        total_sats = 0
        total_count = 0
        
        if content["zaps_received"].is_a?(Hash)
          # Nested style (Nostr.band style)
          total_sats = (content.dig("zaps_received", "msats") || 0).to_i / 1000
          total_count = (content.dig("zaps_received", "count") || 0).to_i
        elsif content["total_satszapped"]
          # Primal specific format seen in logs
          total_sats = content["total_satszapped"].to_i
          total_count = content["total_zap_count"].to_i
        elsif content["sats_zapped"] || content["satszapped"]
          # Other flat formats
          total_sats = (content["sats_zapped"] || content["satszapped"]).to_i
          total_count = (content["zap_count"] || content["zaps_received"] || 0).to_i
        end
        
        @fetched_data[:total_sats] = total_sats
        @fetched_data[:zap_count] = total_count
        @fetched_data[:stats_found] = true
        puts "✅ Stats Parsed: #{@fetched_data[:total_sats]} sats, #{@fetched_data[:zap_count]} zaps"
      rescue => e
        puts "⚠️ Stats Parse Error: #{e.message}"
      end
    end

    def process_profile_event(ev)
      begin
        content = JSON.parse(ev["content"])
        @fetched_data[:profile] = {
          name: content["name"] || content["display_name"],
          picture: content["picture"],
          about: content["about"],
          lud16: content["lud16"],
          nip05: content["nip05"]
        }
        @fetched_data[:profile_found] = true
        puts "✅ Profile Loaded: #{@fetched_data[:profile][:name]}"
      rescue
      end
    end

    def process_zap_event(ev)
      zap = parse_zap(ev)
      @fetched_data[:recent_zaps] << zap if zap[:amount_sats] > 0
    end

    def parse_zap(ev)
      tags = ev["tags"] || []
      amt_msats = 0
      message = nil
      
      if tag = tags.find { |t| t[0] == "amount" }
        amt_msats = tag[1].to_i
      end
      
      if desc = tags.find { |t| t[0] == "description" }
        begin
          req = JSON.parse(desc[1])
          message = req["content"]
          if amt_msats <= 0 && req["tags"]
            req_amt = req["tags"].find { |t| t[0] == "amount" }
            amt_msats = req_amt[1].to_i if req_amt
          end
        rescue
        end
      end
      
      if amt_msats <= 0
        if b11 = tags.find { |t| t[0] == "bolt11" }
          if m = b11[1].match(/^lnbc(\d+)([munp])/)
            val = m[1].to_i
            mult = { 'm' => 100_000_000, 'u' => 100_000, 'n' => 100, 'p' => 0.1 }[m[2]] || 0
            amt_msats = (val * mult).to_i
          end
        end
      end

      { id: ev["id"], amount_sats: amt_msats / 1000, sender: ev["pubkey"], message: message, zapped_at: Time.at(ev["created_at"]) }
    end

    def save_to_db
      tries = 0
      begin
        tries += 1
        profile = NostrProfile.find_or_initialize_by(pubkey: @hex_key)
        profile.assign_attributes(@fetched_data[:profile]) if @fetched_data[:profile_found]
        
        if @fetched_data[:stats_found] && @fetched_data[:total_sats] > 0
          profile.total_sats_cache = @fetched_data[:total_sats]
          profile.zap_count_cache = @fetched_data[:zap_count]
        end
        
        profile.last_fetched_at = Time.now
        return if profile.new_record? && !@fetched_data[:profile_found] && !@fetched_data[:stats_found]
        profile.save!
        
        @fetched_data[:recent_zaps].each do |z|
          begin
            Zap.find_or_create_by!(event_id: z[:id]) do |r|
              r.amount_sats = z[:amount_sats]
              r.sender_pubkey = z[:sender]
              r.receiver_pubkey = @hex_key
              r.message = z[:message]
              r.zapped_at = z[:zapped_at]
            end
          rescue ActiveRecord::RecordNotUnique
          end
        end
      rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique
        retry if tries < 3
      end
    end

    def build_final_response(profile)
      return error_response("Profile not found") unless profile
      zaps = Zap.for_receiver(@hex_key).order(zapped_at: :desc).limit(50)
      
      # Use cache (honest stats)
      total = profile.total_sats_cache.to_i
      count = profile.zap_count_cache.to_i

      {
        total_sats: total,
        zap_count: count,
        recent_zaps: zaps.map { |z| { id: z.event_id, amount_sats: z.amount_sats, sender: z.sender_pubkey, created_at: z.zapped_at, message: z.message } },
        profile: {
          name: profile.name || "Unknown",
          picture: profile.picture,
          about: profile.about,
          lud16: profile.lud16,
          nip05: profile.nip05
        }
      }
    end

    def build_response_from_db(profile)
      build_final_response(profile)
    end

    def decode_npub_to_hex(npub)
      val = npub.to_s.strip
      return val if val.match?(/^[0-9a-f]{64}$/)
      begin
        hrp, data = Bech32.decode(val)
        return nil unless hrp == "npub"
        Bech32.convert_bits(data, 5, 8, false).pack("C*").unpack1("H*")
      rescue
        nil
      end
    end

    def error_response(msg)
      { total_sats: 0, recent_zaps: [], profile: {}, error: msg }
    end
  end
end
