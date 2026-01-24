# Umbra Zap Visualizer

> **Cyberpunk Identity Cards for the Nostr Protocol**

Umbra is a viral tool designed for Nostr users to visualize their Zap statistics in a high-fidelity, cyberpunk-themed identity card. It serves as a "Trojan Horse" for onboarding users to the Umbra ecosystem by providing shareable, visually striking social assets.

![Umbra Card Example](https://zap.0xumbralabs.xyz/preview.png)

## Core Features

- **Nostr Integration**: Fetches real-time profile metadata (Kind 0) and Zap statistics (Kind 9735) via NIP-05 and Nostr relays.
- **Cyberpunk Aesthetics**: Features a neon-drenched, glitch-art inspired UI with multiple themes (Matrix, Cyberpunk, Oceanic, Inferno, Royal).
- **Identity Cards**: Generates downloadable, high-resolution PNG cards showcasing:
  - Total Sats Received (Impact)
  - Transaction Count (Events)
  - Average Zap Size
  - User Avatar & Bio (or randomized cyberpunk quotes)
  - NIP-05 Verification Address
  - Dynamic QR Code to user's profile
- **Privacy First**: No user accounts, no tracking, no database persistence of user data.
- **Tech Stack**: Built with Ruby on Rails 7, TailwindCSS, Hotwire (Turbo/Stimulus), and Puppeteer for headless image generation.

## Getting Started

### Prerequisites

- Ruby 3.3.4+
- PostgreSQL
- Chrome/Chromium (for Puppeteer image generation)
- Node.js & Yarn (for asset compilation)

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/0xUmbraLabs/zap-visualizer.git
   cd zap-visualizer
   ```

2. **Install dependencies**
   ```bash
   bundle install
   yarn install
   ```

3. **Setup Database**
   ```bash
   bin/rails db:prepare
   ```

4. **Environment Configuration**
   Copy `.env.example` to `.env` and configure your settings:
   ```bash
   cp .env.example .env
   ```

### Running Locally

Start the Rails server and background jobs:

```bash
bin/dev
```
Or manually:
```bash
bin/rails server
bundle exec rake solid_queue:start
```

Visit `http://localhost:3000` to start generating cards.

## Usage

1. Enter your Nostr `npub` (e.g., `npub1...`) on the home page.
2. Select a visual theme.
3. View your generated Cyberpunk Identity Card.
4. Click **DOWNLOAD** to save the card as a PNG image.

## Architecture

- **Backend**: Ruby on Rails 7.2 (API + HTML)
- **Frontend**: Hotwire (Turbo Streams for real-time updates) + TailwindCSS
- **Image Gen**: `Groves` gem wrapping `Puppeteer` to screenshot the card UI.
- **Job Queue**: `Solid Queue` (DB-backed) for async processing.

## License

MIT License. See [LICENSE](LICENSE) for details.

---
*Built with ⚡ by [0xUmbraLabs](https://0xumbralabs.xyz)*
