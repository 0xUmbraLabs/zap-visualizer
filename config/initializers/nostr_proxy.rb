# config/initializers/nostr_proxy.rb
require 'nostr'
require 'uri'

module Nostr
  class Client
    private

    # Monkey-patch to add proxy support from environment variables
    def build_websocket_client(relay_url)
      options = { tls: { verify_peer: false } }
      
      # Check for proxy env vars
      proxy_url = ENV['http_proxy'] || ENV['HTTP_PROXY'] || ENV['https_proxy'] || ENV['HTTPS_PROXY'] || ENV['all_proxy'] || ENV['ALL_PROXY']
      
      if proxy_url.present?
        # Faye::WebSocket proxy option expects 'origin'
        options[:proxy] = { origin: proxy_url }
        Rails.logger.info "🔌 Using Proxy for Nostr: #{proxy_url}"
      end
      
      Faye::WebSocket::Client.new(relay_url, [], options)
    end
  end
end
