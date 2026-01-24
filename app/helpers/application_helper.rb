module ApplicationHelper
  def qr_code_svg(data, size: 10, module_size: 2, screenshot: false)
    require "rqrcode"
    level = screenshot ? :h : :m
    qr = RQRCode::QRCode.new(data, size: size, level: level)
    svg = qr.as_svg(module_size: module_size, color: "currentColor", background: :transparent, viewbox: true, use_path: true)
    # Clean up attributes for responsiveness
    svg.gsub(/width="[^"]*"/, "").gsub(/height="[^"]*"/, "").html_safe
  end

  def format_sats(number)
    return "0" if number.nil? || number.to_i.zero?

    num = number.to_i

    if num >= 1_000_000
      "#{(num.to_f / 1_000_000).round(2)}M"
    elsif num >= 1_000
      "#{(num.to_f / 1_000).round(2)}K"
    else
      num.to_s.reverse.gsub(/(\d{3})(?=\d)/, '\\1,').reverse
    end
  end
end
