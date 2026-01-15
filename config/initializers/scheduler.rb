require "rufus-scheduler"

scheduler = Rufus::Scheduler.new

scheduler.every "1h" do
  Rails.logger.info "[Scheduler] Running CleanupOldImagesJob"
  CleanupOldImagesJob.perform_later
end

Thread.new do
  scheduler.join
end if Rails.env.production? || Rails.env.development?
