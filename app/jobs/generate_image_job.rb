class GenerateImageJob < ApplicationJob
  queue_as :default

  def perform(npub, stats_data = nil)
    filepath = ImageGenerator.generate_screenshot(npub)

    filename = File.basename(filepath)
    broadcast_turbo_stream(npub, filename)
  rescue => e
    Rails.logger.error "Image generation failed: #{e.message}"
    broadcast_error(npub, e.message)
  end

  private

  def broadcast_turbo_stream(npub, filename)
    download_url = "/downloads/#{filename}"

    turbo_stream = ApplicationController.render(
      template: "zaps/_download_button",
      locals: { npub: npub, download_url: download_url }
    )

    ActionCable.server.broadcast(
      "zap_#{npub}",
      turbo_stream
    )
  end

  def broadcast_error(npub, error_message)
    turbo_stream = ApplicationController.render(
      template: "zaps/_error_message",
      locals: { npub: npub, error_message: error_message }
    )

    ActionCable.server.broadcast(
      "zap_#{npub}",
      turbo_stream
    )
  end
end
