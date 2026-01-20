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
        result = NostrService::ZapFetcher.new(@npub).call

        if result[:error]
          puts "\n\n🔴 [DEBUG] ZAP FETCH ERROR:"
          puts result[:error]
          puts "=================================================\n\n"

          flash[:alert] = result[:error]
          redirect_to root_path
        else
          @recent_zaps = result[:recent_zaps]
          @total_sats = result[:total_sats]
          @stats_data = { total_sats: @total_sats, recent_zaps: @recent_zaps }
          @profile = result[:profile] || {}
          @relay_latency = result[:relay_latency]
          @relay_url = result[:relay_url]

          # Update QR URL to use njump for universal compatibility
          @qr_url = "https://api.qrserver.com/v1/create-qr-code/?size=200x200&data=#{CGI.escape("https://njump.me/#{@npub}")}&color=#{@theme_colors[:primary].gsub('#', '')}&bgcolor=transparent&format=svg"

          # Proactively trigger image generation for social previews
          GenerateImageJob.perform_later(@npub, @stats_data, @theme)
        end
      end

      format.png do
        filepath = Rails.root.join("public", "downloads", "#{@npub}_#{@theme}.png")

        unless File.exist?(filepath)
          # Trigger generation if not found
          ImageGenerator.generate_screenshot(@npub, theme: @theme)
        end

        if File.exist?(filepath)
          send_file filepath, type: "image/png", disposition: "inline"
        else
          # Fallback to a default image if generation fails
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
    npub = params[:npub]
    total_sats = params[:total_sats].to_i
    recent_zaps = JSON.parse(params[:recent_zaps] || "[]")
    theme = params[:theme] || "matrix"

    stats_data = {
      total_sats: total_sats,
      recent_zaps: recent_zaps
    }

    GenerateImageJob.perform_later(npub, stats_data, theme)

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace(
          "image_generation_#{npub}",
          partial: "zaps/generating_spinner",
          locals: { npub: npub }
        )
      end
      format.html { redirect_to zap_path(npub, theme: theme) }
    end
  end
end
