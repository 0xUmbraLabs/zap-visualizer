require "puppeteer"

class ImageGenerator
  def self.generate_screenshot(npub, theme: "matrix")
    new(npub, theme).generate
  end

  def initialize(npub, theme = "matrix")
    @npub = npub
    @theme = theme
    host = ENV.fetch("APP_HOST", "localhost:3001")
    @url = "http://#{host}/zaps/#{npub}?theme=#{theme}"

    Rails.logger.debug "[ImageGenerator] Starting: npub=#{@npub}, theme=#{@theme}"
    Rails.logger.debug "[ImageGenerator] URL: #{@url}"
    Rails.logger.debug "[ImageGenerator] Chrome path: #{chrome_path}"
    Rails.logger.debug "[ImageGenerator] APP_HOST: #{ENV.fetch('APP_HOST', 'localhost:3001')}"
  end

  def generate
    screenshot_path = Rails.root.join("public", "downloads", "#{@npub}_#{@theme}.png").to_s

    Puppeteer.launch(
      headless: true,
      executable_path: chrome_path,
      args: [ "--no-sandbox", "--disable-setuid-sandbox", "--disable-dev-shm-usage", "--disable-gpu", "--force-device-scale-factor=2" ]
    ) do |browser|
      Rails.logger.debug "[ImageGenerator] Puppeteer launched successfully"
      page = browser.new_page
      page.viewport = Puppeteer::Viewport.new(width: 1800, height: 1000)

      Rails.logger.debug "[ImageGenerator] About to navigate to: #{@url}"

      begin
        page.goto(@url, wait_until: "domcontentloaded", timeout: 30000)
        Rails.logger.debug "[ImageGenerator] Page loaded with domcontentloaded"

        sleep 5
        Rails.logger.debug "[ImageGenerator] Additional wait completed"
      rescue => e
        Rails.logger.error "[ImageGenerator] Goto failed: #{e.class} - #{e.message}"
        Rails.logger.error "[ImageGenerator] Backtrace: #{e.backtrace.first(5).join("\n")}"

        begin
          page_title = page.title rescue "N/A"
          page_url = page.url rescue "N/A"
          Rails.logger.debug "[ImageGenerator] Page state - title: #{page_title}, url: #{page_url}"
        rescue => e2
          Rails.logger.debug "[ImageGenerator] Could not get page state: #{e2.message}"
        end

        raise
      end

      # Hide elements that shouldn't be in screenshot
      page.evaluate <<~JS
        () => {
          // Hide excluded sections
          const excluded = document.querySelectorAll('[data-screenshot-exclude]');
          excluded.forEach(el => el.style.display = 'none');

          // Hide animated effects
          const scanlines = document.querySelectorAll('.scanline-sweep, .grid-pattern, .scanlines, .noise-overlay, .particle');
          scanlines.forEach(el => el.style.display = 'none');

          // Hide glitch effects on text
          document.querySelectorAll('.glitch').forEach(el => {
            el.classList.remove('glitch');
          });
          const glitchElements = document.querySelectorAll('.glitch::before, .glitch::after');
          glitchElements.forEach(el => el.style.display = 'none');

          // Remove filter effects for clean screenshot
          document.querySelectorAll('.hero-glow, .label-glow, .qr-hologram').forEach(el => {
            el.style.filter = 'none';
            el.style.textShadow = 'none';
            el.style.boxShadow = 'none';
          });

          // Force a reflow
          document.body.offsetHeight;
        }
      JS

      # Force repaint to ensure styles are applied
      sleep 2

      # Capture the main stats card with high resolution
      screenshot_element(page, screenshot_path)
    end

    screenshot_path
  end

  private

  def chrome_path
    ENV["PUPPETEER_EXECUTABLE_PATH"] || "/usr/bin/google-chrome-stable"
  end

  def screenshot_element(page, output_path)
    Rails.logger.debug "[ImageGenerator] Looking for #zap-stats-card element"

    # Find the main stats card element
    card = page.query_selector("#zap-stats-card")

    if card
      Rails.logger.debug "[ImageGenerator] Found #zap-stats-card element"

      # Get the bounding box after layout changes
      box = card.bounding_box
      if box
        Rails.logger.debug "[ImageGenerator] Bounding box: #{box.inspect}"

        # Screenshot the card element directly
        card.screenshot(path: output_path)
        return
      end
    end

    Rails.logger.debug "[ImageGenerator] #zap-stats-card not found, using full page fallback"

    # Fallback to full page if selector fails
    page.screenshot(path: output_path, full_page: true)
  end
end
