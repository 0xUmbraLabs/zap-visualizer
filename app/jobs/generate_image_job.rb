class GenerateImageJob < ApplicationJob
  queue_as :default

  def perform(npub, stats_data = nil, theme = "matrix")
    filepath = ImageGenerator.generate_screenshot(npub, theme: theme)

    filename = File.basename(filepath)
    broadcast_download_link(npub, filename)
  rescue => e
    Rails.logger.error "Image generation failed: #{e.message}"
    broadcast_error_simple(npub, e.message)
  end

  private

  def broadcast_download_link(npub, filename)
    download_url = "/downloads/#{filename}"

    turbo_stream = <<~HTML
      <turbo-stream action="replace" target="image_generation_#{npub}">
        <template>
          <div id="image_generation_#{npub}" class="mt-8 text-center">
            <a href="#{download_url}" download class="inline-block bg-green-600 hover:bg-green-500 text-black font-bold py-3 px-8 rounded shadow-lg transition-transform transform hover:scale-105">
              📥 Download Image (#{File.size(Rails.root.join('public', 'downloads', filename)) / 1024}KB)
            </a>
          </div>
        </template>
      </turbo-stream>
    HTML

    ActionCable.server.broadcast(
      "zap_#{npub}",
      turbo_stream
    )
  end

  def broadcast_error_simple(npub, error_message)
    turbo_stream = <<~HTML
      <turbo-stream action="replace" target="image_generation_#{npub}">
        <template>
          <div id="image_generation_#{npub}" class="mt-8 text-center">
            <div class="p-4 bg-red-500/20 border border-red-500/50 text-red-400 rounded font-mono text-sm">
              Error: #{error_message}
            </div>
          </div>
        </template>
      </turbo-stream>
    HTML

    ActionCable.server.broadcast(
      "zap_#{npub}",
      turbo_stream
    )
  end
end
