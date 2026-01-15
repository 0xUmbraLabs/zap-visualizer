class ZapChannel < ApplicationCable::Channel
  def subscribed
    stream_from "zap_#{params[:npub]}"
  end

  def unsubscribed
  end
end
