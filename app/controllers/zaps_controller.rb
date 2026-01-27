class ZapsController < ApplicationController
  skip_before_action :verify_authenticity_token, only: [ :create, :capture ]

  THEME_COLORS = {
    "matrix" => { primary: "#00ff00", secondary: "#00cc00", bg: "green-950", text: "text-green-400", border: "border-green-500", bg_light: "bg-green-900", name: "MATRIX" },
    "cyberpunk" => { primary: "#ff00ff", secondary: "#00ffff", bg: "purple-950", text: "text-fuchsia-400", border: "border-fuchsia-500", bg_light: "bg-purple-900", name: "CYBERPUNK" },
    "oceanic" => { primary: "#00bfff", secondary: "#1e90ff", bg: "blue-950", text: "text-sky-400", border: "border-sky-500", bg_light: "bg-blue-900", name: "OCEAN" },
    "inferno" => { primary: "#ff4500", secondary: "#ff6600", bg: "red-950", text: "text-orange-500", border: "border-orange-500", bg_light: "bg-red-900", name: "INFERNO" },
    "royal" => { primary: "#ffd700", secondary: "#ffaa00", bg: "amber-950", text: "text-amber-400", border: "border-amber-500", bg_light: "bg-amber-900", name: "ROYAL" }
  }

  def new
    @npub = params[:npub]
    @theme = params[:theme] || "matrix"
    @theme_colors = THEME_COLORS[@theme] || THEME_COLORS["matrix"]
  end

  def show
    @npub = params[:npub]
    @theme = params[:theme] || "matrix"
    @theme_colors = THEME_COLORS[@theme] || THEME_COLORS["matrix"]

    respond_to do |format|
      format.html do
        # Use our refined fetcher which uses the DB and handles staleness
        result = NostrService::ZapFetcher.new(@npub).call

        if result[:error]
          flash[:alert] = result[:error]
          redirect_to root_path
        else
          @recent_zaps = result[:recent_zaps]
          @total_sats = result[:total_sats]
          @zap_count = result[:zap_count] || 0
          @stats_data = { total_sats: @total_sats, zap_count: @zap_count, recent_zaps: @recent_zaps }
          @profile = result[:profile] || {}
          @btc_height = result[:btc_height] || "888888"
          @relay_url = result[:relay_url]

          # Phase 1: Disabled auto-screenshot generation
          # Screenshot now generated only on explicit Download button click
          # This eliminates background job crashes and Chrome stability issues
          # GenerateImageJob.perform_later(@npub, @stats_data, @theme)
        end
      end

      format.png do
        filepath = Rails.root.join("public", "downloads", "#{@npub}_#{@theme}.png")

        unless File.exist?(filepath)
          # Trigger generation if not found (sync for the PNG request)
          ImageGenerator.generate_screenshot(@npub, theme: @theme)
        end

        if File.exist?(filepath)
          send_file filepath, type: "image/png", disposition: "inline"
        else
          render plain: "Image not found", status: :not_found
        end
      end
    end
  end

  def create
    npub = params[:npub]
    theme = params[:theme] || "matrix"

    if npub.present?
      redirect_to zap_path(npub, theme: theme)
    else
      redirect_to root_path, alert: "Please enter a valid npub"
    end
  end

  def capture
    @npub = params[:npub]
    total_sats = params[:total_sats].to_i
    recent_zaps = JSON.parse(params[:recent_zaps] || "[]")
    theme = params[:theme] || "matrix"

    stats_data = {
      total_sats: total_sats,
      recent_zaps: recent_zaps
    }

    Rails.logger.info "[Capture] Starting screenshot generation for #{@npub} (theme: #{theme})"

    begin
      filepath = Timeout.timeout(45) do
        ImageGenerator.generate_screenshot(@npub, theme: theme)
      end

      if File.exist?(filepath)
        filename = "umbra_zap_#{@npub[0..8]}_#{@theme}.png"
        Rails.logger.info "[Capture] Screenshot generated successfully: #{filename}"
        send_file filepath, type: "image/png", disposition: "attachment", filename: filename
      else
        Rails.logger.error "[Capture] Screenshot file not found: #{filepath}"
        flash[:alert] = "Screenshot generation failed. Please try again."
        redirect_to zap_path(@npub, theme: theme)
      end
    rescue Timeout::Error => e
      Rails.logger.error "[Capture] Timeout after 45s: #{e.message}"
      flash[:alert] = "Screenshot generation timed out. Please try again."
      redirect_to zap_path(@npub, theme: theme)
    rescue => e
      Rails.logger.error "[Capture] Failed: #{e.class} - #{e.message}"
      Rails.logger.error "[Capture] Backtrace: #{e.backtrace.first(5).join("\n")}"
      flash[:alert] = "Screenshot generation failed: #{e.message}"
      redirect_to zap_path(@npub, theme: theme)
    end
  end
end
