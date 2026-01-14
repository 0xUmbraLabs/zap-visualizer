# Project Umbra: Zap Visualizer (Hybrid Arch)

## 1. Core Philosophy
- **Identity:** "Umbra" (Sovereign Individual). Zero KYC.
- **Workflow:** Local Dev (AMD64/Linux) -> Remote Build -> Prod (Oracle ARM64).
- **AI Model:** DeepSeek V3.2 (Via OpenRouter for anonymity).

## 2. Tech Stack (The "One-Person" Stack)
- **Framework:** Ruby on Rails 8.0 (or 7.2+).
- **Frontend:** Hotwire (Turbo + Stimulus) via Importmaps. NO Node.js/Webpack.
- **CSS:** TailwindCSS (via `tailwindcss-rails` gem).
- **Database:** PostgreSQL 16+.
- **Background Jobs:** SolidQueue (DB-backed).
- **Cache:** SolidCache (DB-backed).
- **Browser Automation:** Grover + Puppeteer.

## 3. Infrastructure & Compatibility (CRITICAL)
- **Local Env:** Omakub or Omarchy (AMD64). Docker Compose for DB.
- **Production:** Oracle Cloud (Ampere ARM64).
- **Deployment:** Kamal (configured for remote builder on the VPS).
- **Cross-Arch Strategy:**
  - Do NOT build Docker images locally.
  - We will use the Oracle VPS to build the image (Native ARM build) during deployment.
- **Puppeteer Strategy:**
  - Local: Use default Puppeteer chrome.
  - Prod: Use system `chromium` via apt-get to avoid arch mismatch.
  - Config: `PUPPETEER_EXECUTABLE_PATH` env var to switch logic.

## 4. MVP Data Flow
1.  **Input:** User inputs `npub` or LN Address.
2.  **Sync Fetch:** Controller calls `NostrService` (Timeout: 2s).
3.  **View Render:** Returns HTML card with Neon/Cyberpunk CSS.
4.  **Async Export:** 
    - `ImageGeneratorJob` (SolidQueue) launches headless browser.
    - Captures screenshot -> Saves to ActiveStorage.
    - Broadcasts Turbo Stream download link.

## 5. Directory Plan
- `app/services/nostr/fetcher.rb` (Relay logic)
- `app/jobs/capture_job.rb` (Grover logic)
- `docker-compose.yml` (Local DB only)
