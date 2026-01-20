require "puppeteer"

class ImageGenerator
  def self.generate_screenshot(npub, theme: "matrix")
    new(npub, theme).generate
  end

  def initialize(npub, theme = "matrix")
    @npub = npub
    @theme = theme
    @url = "http://localhost:3000/zaps/#{npub}?theme=#{theme}"
  end

  def generate
    screenshot_path = Rails.root.join("public", "downloads", "#{@npub}_#{@theme}.png").to_s

    Puppeteer.launch(
      headless: true,
      executable_path: chrome_path,
      args: [ "--no-sandbox", "--disable-setuid-sandbox", "--disable-dev-shm-usage", "--disable-gpu" ]
    ) do |browser|
      page = browser.new_page
      page.viewport = Puppeteer::Viewport.new(width: 1200, height: 630) # Landscape for Command Center layout

      page.goto(@url, wait_until: "networkidle0")

      # Wait for content to load
      sleep 2

      # Hide any remaining button sections
      page.evaluate <<~JS
        () => {
          const buttons = document.querySelectorAll('[data-screenshot-exclude]');
          buttons.forEach(el => el.style.display = 'none');
        }
      JS

      # Capture the main stats card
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
      # Screenshot the card element
      box = card.bounding_box
      if box
        # Screenshot with some padding
        padding = 20
        page.screenshot(
          path: output_path,
          clip: {
            x: box.x - padding,
            y: box.y - padding,
            width: box.width + (padding * 2),
            height: box.height + (padding * 2)
          }
        )
        return
      end
    end

    # Fallback to full page if selector fails
    page.screenshot(path: output_path, full_page: true)
  end
end
