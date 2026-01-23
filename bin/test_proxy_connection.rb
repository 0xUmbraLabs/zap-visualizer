#!/usr/bin/env ruby
require 'bundler/inline'

gemfile do
  source 'https://rubygems.org'
  gem 'faye-websocket'
  gem 'eventmachine'
end

require 'faye/websocket'
require 'eventmachine'
require 'json'
require 'uri'

# CONFIG
RELAY_URL = "wss://nos.lol"
PROXY_URL = "http://127.0.0.1:20171"
NPUB_HEX = "82341f882b6eabcd2ba7f1ef90aad961cf074af15b9ef44a09f9d2a8fbfbe6a2" # Jack

puts "🔍 DIAGNOSTIC: Testing WebSocket Connection via HTTP Proxy"
puts "Target: #{RELAY_URL}"
puts "Proxy:  #{PROXY_URL}"

EM.run {
  options = { tls: { verify_peer: false } }
  
  if PROXY_URL
    uri = URI.parse(PROXY_URL)
    options[:proxy] = {
      origin: PROXY_URL,
      headers: { "User-Agent" => "Ruby/Diagnostic" }
    }
  end

  ws = Faye::WebSocket::Client.new(RELAY_URL, [], options)

  ws.on :open do |event|
    puts "✅ CONNECTED!"
    puts "📤 Sending REQ..."
    # Request metadata (kind 0)
    req = ["REQ", "test_sub_#{rand(1000)}", { kinds: [0], authors: [NPUB_HEX], limit: 1 }]
    ws.send(req.to_json)
  end

  ws.on :message do |event|
    puts "📨 RECEIVED: #{event.data}"
    EM.stop
  end

  ws.on :close do |event|
    puts "❌ CLOSED: #{event.code} #{event.reason}"
    EM.stop
  end

  ws.on :error do |event|
    puts "⚠️ ERROR: #{event.inspect}"
  end
  
  # Timeout
  EM.add_timer(10) do
    puts "⏰ TIMEOUT (No data received)"
    EM.stop
  end
}
