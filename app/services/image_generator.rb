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
    screenshot_path = Rails.root.join("public", "downloads", "#{@npub}.png").to_s

    Puppeteer.launch(
      headless: true,
      executable_path: chrome_path,
      args: [ "--no-sandbox", "--disable-setuid-sandbox", "--disable-dev-shm-usage", "--disable-gpu" ]
    ) do |browser|
      page = browser.new_page
      page.viewport = Puppeteer::Viewport.new(width: 800, height: 1200)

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

      # Capture only the stats card
      screenshot_element(page, screenshot_path)
    end

    screenshot_path
  end

  private

  def chrome_path
    ENV["PUPPETEER_EXECUTABLE_PATH"] || "/usr/bin/google-chrome-stable"
  end

  def screenshot_element(page, output_path)
    # Find the stats card element
    card = page.query_selector("#zap-stats-card")

    if card
      box = card.bounding_box
      if box
        # Screenshot just the card element
        page.screenshot(
          path: output_path,
          clip: {
            x: box.x,
            y: box.y,
            width: box.width,
            height: box.height
          }
        )
        return
      end
    end

    # Fallback
    page.screenshot(path: output_path, full_page: true)
  end
end
