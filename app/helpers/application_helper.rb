module ApplicationHelper
  def qr_code_svg(data, size: 10, module_size: 2)
    require "rqrcode"
    qr = RQRCode::QRCode.new(data, size: size, level: :m)
    qr.as_svg(module_size: module_size, color: "000000", viewbox: true).html_safe
  end
end
