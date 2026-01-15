Rails.application.config.after_initialize do
  Rails.application.routes.default_url_options[:protocol] = "http"
  Rails.application.routes.default_url_options[:host] = nil
end
