Grover.configure do |config|
  config.options = {
    format: "png",
    viewport: {
      width: 800,
      height: 1000
    },
    wait_until: "networkidle0",
    execute_script: "document.body.style.backgroundColor = 'transparent'"
  }
  config.use_png_middleware = false
end

# Use system Chrome/Chromium if available
chrome_path = ENV.fetch("PUPPETEER_EXECUTABLE_PATH") { "/usr/bin/google-chrome-stable" }
if File.exist?(chrome_path)
  ENV["PUPPETEER_EXECUTABLE_PATH"] = chrome_path
end
