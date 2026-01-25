require "puppeteer"

class ImageGenerator
  def self.generate_screenshot(npub, theme: "matrix")
    new(npub, theme).generate
  end

  def initialize(npub, theme = "matrix")
    @npub = npub
    @theme = theme
    host = ENV.fetch('APP_HOST', 'localhost:3000')
    @url = "http://#{host}/zaps/#{npub}?theme=#{theme}"
  end

  def generate
    screenshot_path = Rails.root.join("public", "downloads", "#{@npub}_#{@theme}.png").to_s

    Puppeteer.launch(
      headless: true,
      executable_path: chrome_path,
      args: [ "--no-sandbox", "--disable-setuid-sandbox", "--disable-dev-shm-usage", "--disable-gpu", "--force-device-scale-factor=2" ]
    ) do |browser|
      page = browser.new_page
      page.viewport = Puppeteer::Viewport.new(width: 1800, height: 1000)

      page.goto(@url, wait_until: "networkidle0")

      # Wait for content to load
      sleep 3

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
    # Find the main stats card element
    card = page.query_selector("#zap-stats-card")

    if card
      # Get the bounding box after layout changes
      box = card.bounding_box
      if box
        # Screenshot the card element directly
        card.screenshot(path: output_path)
        return
      end
    end

    # Fallback to full page if selector fails
    page.screenshot(path: output_path, full_page: true)
  end
end
