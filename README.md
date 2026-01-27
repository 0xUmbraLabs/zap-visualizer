# ⚡ Zap Visualizer

> **Level up your Nostr identity with high-octane Cyberpunk Identity Cards.**

Zap Visualizer is a specialized tool that transforms your Nostr Zap statistics into visually stunning, neon-drenched identity cards. Perfect for sharing on social media to showcase your impact in the Bitcoin ecosystem.

![Zap Visualizer Preview](public/preview.png)
*(Note: Add your screenshot as `public/preview.png` to display it here)*

## 🚀 Key Features

- **Decentralized Data**: Fetches real-time profile metadata (Kind 0) and Zap statistics (Kind 9735) directly from the Nostr protocol.
- **5 Multi-Style Themes**: Choose your vibe from **Matrix**, **Cyberpunk**, **Oceanic**, **Inferno**, or **Royal**.
- **Data-Driven Visuals**: Automatically calculates and displays:
  - **Total Sats Received**: Your total ecosystem impact.
  - **Transaction Count**: Total number of zap events.
  - **NIP-05 Verification**: Showcases your verified identity.
  - **Dynamic QR Code**: Instant routing to your Nostr profile.
- **Cyberpunk Aesthetics**: Glitch-art inspired UI with CRT scanlines, neon glows, and tactical data overlays.
- **High-Res Downloads**: Generate and download high-quality PNGs ready for sharing.

## 🛡️ Privacy & Ethics

- **No Tracking**: We don't use cookies or analytics.
- **No Persistence**: Your personal Nostr data is fetched on-the-fly and never permanently stored in our database.
- **Open Source**: Transparent and auditable codebase.

## 🛠️ Technical Overview

Built for performance and stability:
- **Core**: Ruby on Rails 7.2 + PostgreSQL.
- **Real-time**: Hotwire (Turbo & Stimulus) for seamless theme switching.
- **Rendering**: Headless Chrome (Puppeteer) for pixel-perfect image generation.
- **Deployment**: Fully Dockerized for easy local or cloud setup.

---

## 🏗️ Quick Setup

If you wish to run a local instance:

1. **Environment**: Ensure you have Docker installed.
2. **Launch**: 
   ```bash
   docker-compose up -d
   ```
3. **Initialize**:
   ```bash
   bin/rails db:prepare
   ```
4. **Access**: Open `http://localhost:3001`

---

*Built with ⚡ by [0xUmbraLabs](https://0xumbralabs.xyz)*
