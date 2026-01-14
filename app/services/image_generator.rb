require "puppeteer"

class ImageGenerator
  def self.generate_screenshot(npub)
    new(npub).generate
  end

  def initialize(npub)
    @npub = npub
    @url = "http://localhost:3000/zaps/#{npub}"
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

      screenshot_element(page, screenshot_path)
    end

    screenshot_path
  end

  private

  def chrome_path
    ENV["PUPPETEER_EXECUTABLE_PATH"] || "/usr/bin/google-chrome-stable"
  end

  def screenshot_element(page, output_path)
    card_selector = ".bg-slate-800.border-2.border-green-500"

    card = page.query_selector(card_selector)

    if card
      box = card.bounding_box
      if box
        page.screenshot(
          path: output_path,
          clip: {
            x: box.x,
            y: box.y,
            width: [ box.width, 800 ].min,
            height: [ box.height, 1200 ].min
          }
        )
        return
      end
    end

    page.screenshot(path: output_path, full_page: false)
  end
end
