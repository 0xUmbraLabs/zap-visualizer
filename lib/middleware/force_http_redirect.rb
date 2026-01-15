class ForceHttpRedirect
  def initialize(app)
    @app = app
  end

  def call(env)
    status, headers, response = @app.call(env)

    if status == 302 || status == 301
      if headers["Location"]&.start_with?("https://")
        headers["Location"] = headers["Location"].gsub("https://", "http://")
      end
    end

    [ status, headers, response ]
  end
end
