class CleanupOldImagesJob < ApplicationJob
  queue_as :default

  def perform
    downloads_dir = Rails.root.join("public", "downloads")
    return unless downloads_dir.exist?

    cutoff_time = 1.hour.ago

    downloads_dir.children.each do |file|
      next unless file.file?
      next unless file.extname == ".png"
      next if [ "og-default.png", "preview.png" ].include?(file.basename.to_s)

      if file.mtime < cutoff_time
        file.delete
        Rails.logger.info "Deleted old image: #{file.basename} (#{(Time.now - file.mtime).to_i / 60} minutes old)"
      end
    end
  rescue => e
    Rails.logger.error "Image cleanup failed: #{e.message}"
    Rails.logger.error e.backtrace.join("\n")
  end
end
