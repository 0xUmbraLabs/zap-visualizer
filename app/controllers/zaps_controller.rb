class ZapsController < ApplicationController
  skip_before_action :verify_authenticity_token, only: :create

  def new
    @npub = params[:npub]
  end

  def show
    @npub = params[:npub]

    result = NostrService::ZapFetcher.new(@npub).fetch

    if result[:error]
      puts "\n\n🔴 [DEBUG] ZAP FETCH ERROR:"
      puts result[:error]
      puts "=================================================\n\n"

      flash[:alert] = result[:error]
      redirect_to root_path
    else
      @total_sats = result[:total_sats]
      @recent_zaps = result[:recent_zaps]
      @stats_data = { total_sats: @total_sats, recent_zaps: @recent_zaps }
    end
  end

  def create
    npub = params[:npub]

    if npub.present?
      redirect_to zap_path(npub)
    else
      redirect_to root_path, alert: "Please enter a valid npub"
    end
  end

  def capture
    npub = params[:npub]
    total_sats = params[:total_sats].to_i
    recent_zaps = JSON.parse(params[:recent_zaps] || "[]")

    stats_data = {
      total_sats: total_sats,
      recent_zaps: recent_zaps
    }

    GenerateImageJob.perform_later(npub, stats_data)

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace(
          "image_generation_#{npub}",
          partial: "zaps/generating_spinner",
          locals: { npub: npub }
        )
      end
      format.html { redirect_to zap_path(npub) }
    end
  end
end
