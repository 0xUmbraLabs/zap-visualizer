Always use 'very thorough' mode for explore agent searches

---

Explore agent searches should always use 'very thorough' mode for comprehensive results. This is a project-wide preference for maximum search depth.

---

Umbra Zap Visualizer is a Ruby on Rails 7.2.1 web application designed as a "Trojan Horse" viral tool for Nostr users to generate cyberpunk identity cards with their zap statistics.

## Tech Stack & Dependencies
- **Rails**: 7.2.1 (modern Ruby framework)
- **Database**: PostgreSQL (pg gem ~> 1.1)
- **Frontend**: Hotwire stack (turbo-rails + stimulus-rails) for SPA-like pages
- **CSS**: Tailwind CSS (tailwindcss-rails) for utility-first styling
- **JavaScript Management**: Import Maps (importmap-rails) for ESM modules
- **Background Jobs**: Solid Queue (solid_queue ~> 1.2.4) - database-backed job queuing
- **Image Generation**: Puppeteer (puppeteer-ruby v24.35.0) + Grover for headless browser screenshots
- **Nostr Integration**: nostr gem (0.7.0) for decentralized social protocol
- **QR Codes**: rqrcode gem for QR code generation
- **Deployment**: Kamal (2.10.1) for container-based deployment
- **Encoding**: bech32 gem (~> 1.5) for Nostr bech32 encoding/decoding
- **Scheduling**: rufus-scheduler (~> 3.9) for periodic tasks
- **Development Tools**: debug, brakeman (security scanning), rubocop-rails-omakase (Ruby linting)
- **Web Server**: Puma (>= 5.0)

JavaScript dependencies are minimal - only puppeteer for browser automation.

No Redis gem currently installed - Solid Queue is database-backed instead. No bcrypt gem - authentication is placeholder/demo only.

---

The application follows standard Rails MVC architecture with additional service-oriented patterns for business logic encapsulation.

## Major Directories

**app/**: Application code organized by layer**
- **controllers/**: Request handling and response logic (ZapsController for zap management/visualization, SessionsController for placeholder authentication, HealthController for status checks)
- **services/**: Business logic encapsulation (ImageGenerator for screenshot creation, Quotes for static quote data, NostrService module with ZapFetcher for Nostr protocol integration)
- **jobs/**: Background job processing (GenerateImageJob for async image generation, CleanupOldImagesJob for maintenance)
- **models/**: Data layer (currently minimal with only ApplicationRecord base class)
- **views/**: Presentation layer organized by controller (zaps/, sessions/, layouts/, pwa/)
- **channels/**: Real-time communication (ZapChannel for Turbo Stream broadcasts)
- **helpers/**: View utilities (ApplicationHelper with QR code generation)
- **mailers/**: Email sending (currently only ApplicationMailer stub)

**config/**: Rails configuration**
- **routes.rb**: URL routing (resources for zaps, sessions, health checks)
- **database.yml**: Multi-environment Postgres configuration
- **application.rb**: Rails app initialization and defaults
- **environments/**: Environment-specific settings (development.rb, production.rb, test.rb)
- **initializers/**: One-time setup (scheduler.rb, rqrcode.rb, content_security_policy.rb, filter_parameter_logging.rb, permissions_policy.rb, inflections.rb, assets.rb, force_http.rb, force_http_redirect.rb)

**lib/**: Custom libraries and middleware**
- **middleware/**: Custom Rack middleware (force_http_redirect.rb)
- **tasks/**: Rake tasks (custom automation scripts)

**db/**: Database schema and migrations**
- Currently uses Solid Queue tables for job management

**public/**: Static assets and generated downloads**
- downloads/: PNG files for user downloads

**bin/**: Executable Rails scripts**
- docker-entrypoint: Docker container startup script

**tmp/**: Temporary files and cache**

**log/**: Application logs**

**node_modules/**: JavaScript dependencies (Puppeteer)

## Architecture Patterns

1. **Service Objects Pattern**: Business logic (Nostr data fetching, image generation) extracted into dedicated service classes for testability and reusability.

2. **Background Jobs**: Solid Queue provides database-backed async job processing for image generation and cleanup tasks without needing Redis.

3. **Turbo Streams**: ActionCable channels (ZapChannel) enable real-time UI updates for long-running operations like image generation.

4. **Placeholder Authentication**: SessionsController implements basic form-based auth without database backing - likely for demo/development purposes.

5. **Configuration via Initializers**: One-time setup code (scheduler, QR codes, CSP) placed in config/initializers.

6. **Stateless Design**: Application is designed as viral tool with minimal state management - no user accounts, no session persistence.

7. **Container-Based Deployment**: Docker multi-stage builds for production deployment on ARM64 VPS with remote building.

The codebase emphasizes separation of concerns with clear boundaries between controllers (requests), services (business logic), jobs (background work), and views (presentation).

---

The codebase follows standard Rails conventions with some custom patterns for Nostr/Bitcoin-specific functionality.

## Naming Conventions

- **Classes**: CamelCase (ZapsController, SessionsController, ZapFetcher, ImageGenerator, Quotes)
- **Methods**: snake_case (def fetch, def new, def show, def create, def random)
- **Constants**: UPPER_SNAKE_CASE (THEME_COLORS, RELAY_URL, TIMEOUT)
- **Instance Variables**: @prefix (@npub, @theme, @timeframe, @all_zaps, @filtered_zaps, @total_sats)
- **Modules**: CamelCase (NostrService, ApplicationCable, ApplicationRecord)
- **Database Tables**: snake_case (solid_queue_processes, solid_queue_jobs, etc.)

## Code Structure Patterns

1. **Controllers**: Inherit from ApplicationController, use standard Rails actions (index, new, show, create, destroy)
2. **Service Objects**: Encapsulate business logic with clear interfaces (ZapFetcher has fetch method, error handling with hash returns)
3. **Views**: Organized by controller with partials (_form_fields.html.erb, _generating_spinner.html.erb)
4. **Jobs**: Inherit from ApplicationJob, use queue_as for categorization
5. **Helpers**: Provide view utilities (qr_code_svg method for QR generation)

## Error Handling

- **Ruby**: Uses begin/rescue blocks with generic rescue => e pattern
- **Service Layer**: Returns error hashes for API-like responses (e.g., { error: "message", recent_zaps: [], total_sats: 0 })
- **Logging**: Rails.logger.error for production error tracking
- **JavaScript**: Uses try/catch in Puppeteer code

## Style Guidelines (rubocop-rails-omakase)

- Enforced via .rubocop.yml configuration
- Follows Rails community best practices
- No heavy custom overrides detected in codebase

## Recent Development Patterns

1. **Mock Data**: NostrService returns hardcoded mock data in development when MOCK_NOSTR=true for testing without WebSocket dependencies
2. **CSRF Skipping**: ZapsController#skip_before_action for create/capture to allow npub-only form submissions
3. **Theme-Aware CSS**: Uses Ruby ERB to inject theme colors dynamically into inline styles
4. **Minimal JavaScript**: Only vanilla JS for theme selection on welcome page - no frameworks
5. **Environment Variables**: Heavily used (.env, ENV.fetch) for configuration (database passwords, deployment settings)
6. **Early Returns**: Services use early return statements for error conditions to avoid deep nesting

---

The application implements placeholder authentication without real user management or database persistence.

## Authentication Implementation

- **SessionsController** (app/controllers/sessions_controller.rb): Implements basic form-based authentication
  - `create`: Checks if email and password (minimum 8 chars) are provided, always "authenticates" (never validates against database)
  - `destroy`: Flashes logout message and redirects to login
  - Routes: /login, /logout, /signup (redirects to login), /password/reset (redirects to login)

- **ApplicationController**: No authentication methods, no current_user helper, no before_action filters for auth
- **Routes**: No authenticated resource routes, no session management beyond basic redirects
- **No User Model**: No database tables for user accounts or credentials
- **Password Hashing**: bcrypt gem commented out in Gemfile - passwords are plaintext in SessionsController

## Authentication Characteristics

- **Stateless**: Sessions aren't actually stored or managed - login just sets a flash message
- **Placeholder Only**: The authenticate_user method always returns true for non-empty passwords (demo/development purpose)
- **No Session Persistence**: Rails default session handling isn't utilized
- **No Current User Helper**: No user tracking throughout application
- **Security**: CSRF verification skipped for npub form (since it only fetches public data)

## Security Considerations

- CSRF protection is disabled for npub submissions (ZapsController#skip_before_action) since form only fetches public data
- No real user authentication means no authorization checks anywhere in application
- Password validation is minimal (length check only, no strength requirements)
- No password reset functionality implemented
- No remember me or persistent login features

This appears to be placeholder code for development or demo purposes - not production-ready authentication system.
Metadata

---

The application uses Kamal for container-based deployment to VPS with Docker for building and running.

## Deployment Strategy

- **Tool**: Kamal (2.10.1) - Modern Rails deployment gem
- **VPS Target**: Oracle Cloud ARM64 (Ubuntu)
- **Server IP**: 161.33.167.250 (configured in .env)
- **Docker Registry**: Docker Hub (0xUmbraLabs/zap_visualizer)
- **Proxy**: Traefik handles SSL termination and load balancing

## Required Environment Variables (.env)

- **KAMAL_SERVER_IP**: http://161.33.167.250/ (VPS IP with protocol)
- **DOCKER_REGISTRY_USERNAME**: 0xUmbraLabs
- **DOCKER_REGISTRY_PASSWORD**: Docker Hub password (must be set before deploy)
- **DOCKER_IMAGE_NAME**: 0xUmbraLabs/zap_visualizer
- **ZAP_VISUALIZER_DATABASE_PASSWORD**: Application database password
- **POSTGRES_PASSWORD**: PostgreSQL accessory service password
- **RAILS_MASTER_KEY**: From config/master.key (auto-loaded by Kamal)
- **KAMAL_BUILDER_REMOTE**: ssh://ubuntu@161.33.167.250/docker (remote build on VPS)

## Docker Configuration

- **Multi-stage Build**: Dockerfile uses Ruby 3.3.4 base, installs system dependencies (PostgreSQL client, Chromium), Bundles gems, precompiles assets, creates non-root user
- **Production Image**: Optimized multi-stage build for ARM64 architecture
- **Accessories**: PostgreSQL 16-alpine runs as Kamal accessory service with persistent volumes
- **Traefik Proxy**: Handles HTTPS SSL termination, load balancing, and routing to web container

## Deployment Process

1. **First Deploy**: `kamal setup` - Initializes VPS, builds Docker images, starts accessories (Postgres), deploys web app
2. **Updates**: `kamal deploy` - Rolling updates with zero downtime, builds on remote VPS, restarts web container only
3. **Rollback**: `kamal rollback` - Reverts to previous deployment if issues

## Infrastructure

- **Web Server**: Single Puma instance on VPS IP
- **Database**: PostgreSQL 16 in Docker container with persistent volume
- **No Redis**: Solid Queue used instead (database-backed jobs)
- **No CI/CD**: Manual deployments currently, no automated pipelines

Key advantage: Remote building on ARM64 VPS prevents cross-architecture Docker issues and allows fast, local development with AMD64 while deploying optimized ARM64 builds.

---

The application uses standard Rails build and test commands with some custom development scripts.

## Build Scripts (bin/)

- **rails**: Standard Rails CLI interface for running server, console, generators
- **rake**: Rails task runner for running database migrations and custom tasks
- **setup**: Custom script for initial project setup (development automation)
- **rubocop**: Ruby linting tool (via rubocop-rails-omakase gem)
- **brakeman**: Security vulnerability scanner (development tool)

## Development Scripts

- **docker-entrypoint**: Custom Docker entrypoint that runs `rails db:prepare` before starting server to ensure database is ready

## Testing

- No test framework configured (RSpec, Minitest, etc.)
- No automated test runners in CI/CD
- Tests likely run manually via `rails test` or `rspec` if configured in future

## Key Observations

1. **No Automated Testing**: The codebase appears to rely on manual testing rather than CI/CD pipelines
2. **Development Tools**: Includes brakeman for security scanning and rubocop for code quality
3. **Docker-Centric**: Build and deployment rely heavily on Docker and Kamal
4. **Manual Test Runners**: No test suite is visible, suggesting tests are run manually as needed

Note: CI/CD workflows exist (ci.yml) but may need to be expanded for automated testing if desired.



