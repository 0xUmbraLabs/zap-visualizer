# Deployment Checklist for Umbra: Zap Visualizer

## Prerequisites

### Local Machine
- [ ] Ruby 3.3.4 installed
- [ ] Docker installed
- [ ] Kamal gem installed (`gem install kamal`)
- [ ] SSH key configured for VPS access

### VPS (Oracle Cloud ARM64)
- [ ] Ubuntu 22.04 LTS installed
- [ ] Docker installed
- [ ] SSH port (22) open
- [ ] Ports 80 and 443 open
- [ ] Docker context configured for remote builds

## VPS Setup

### 1. Install Docker on VPS
```bash
# On VPS
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo usermod -aG docker $USER
# Log out and back in
```

### 2. Configure Docker for Remote Builder
```bash
# On LOCAL machine
ssh ubuntu@your-vps-ip
# Set up Docker to accept incoming connections
sudo systemctl edit docker
# Add:
# [Service]
# ExecStart=
# ExecStart=/usr/bin/dockerd -H fd:// -H tcp://0.0.0.0:2375
sudo systemctl restart docker

# Create Docker context for remote builds
docker context create remote --docker "host=ssh://ubuntu@your-vps-ip"
docker context use default  # or your local context
```

### 3. Prepare Docker Hub Account
- [ ] Create Docker Hub account at hub.docker.com
- [ ] Create public repository named `zap-visualizer`

## Local Preparation

### 1. Configure Environment
```bash
# Copy and edit
cp .env.example .env

# Fill in:
# KAMAL_SERVER_IP=your-vps-ip
# DOCKER_REGISTRY_USERNAME=your-docker-hub-username
# DOCKER_IMAGE_NAME=your-username/zap-visualizer
```

### 2. Set Docker Registry Password
```bash
# Option A: Environment variable
export DOCKER_REGISTRY_PASSWORD="your-password"

# Option B: Docker login (Kamal will use cached credentials)
docker login
```

### 3. Create SSH Config (Optional)
```bash
# ~/.ssh/config
Host your-vps-ip
  User ubuntu
  IdentityFile ~/.ssh/id_rsa
```

## Deployment

### 1. First Deployment
```bash
# Setup Docker context for remote build
docker context create remote --docker "host=ssh://ubuntu@your-vps-ip"

# Initial deploy (will build on VPS)
kamal setup

# Or with explicit context
KAMAL_BUILDER_REMOTE="ssh://ubuntu@your-vps-ip/docker" kamal setup
```

### 2. Subsequent Deployments
```bash
# Deploy new version
kamal deploy

# Or with remote builder
KAMAL_BUILDER_REMOTE="ssh://ubuntu@your-vps-ip/docker" kamal deploy
```

### 3. Rollback (if needed)
```bash
kamal rollback
```

## Post-Deployment

### 1. Verify Application
- [ ] Visit http://your-vps-ip
- [ ] Test npub input
- [ ] Test image download
- [ ] Check logs: `kamal logs`

### 2. SSL/HTTPS (Recommended)
```bash
# Install Certbot on VPS
sudo apt install certbot python3-certbot-nginx

# Get certificate
sudo certbot --nginx -d your-domain.com
```

### 3. Enable Redis (Optional, for better WebSocket performance)
Uncomment the `redis:` section in `config/deploy.yml` and redeploy.

## Troubleshooting

### Check Logs
```bash
kamal logs
kamal logs --follow
```

### Access Rails Console
```bash
kamal rails -c "Rails.console"
```

### Restart Application
```bash
kamal restart
```

### Check Container Status
```bash
ssh ubuntu@your-vps-ip
docker ps
docker logs zap-visualizer-web-1
```

## Architecture Notes

- **Local Dev**: Uses Docker Compose for PostgreSQL only
- **Production**: Full Docker deployment on ARM64 VPS
- **Builder**: Remote build on VPS (no cross-architecture issues)
- **Database**: PostgreSQL 16 in Docker container
- **Background Jobs**: Solid Queue (database-backed)
- **Image Generation**: Puppeteer with system Chromium

## Environment Variables Reference

| Variable | Description | Required |
|----------|-------------|----------|
| KAMAL_SERVER_IP | VPS IP or domain | Yes |
| DOCKER_REGISTRY_USERNAME | Docker Hub username | Yes |
| DOCKER_REGISTRY_PASSWORD | Docker Hub password | Yes |
| DOCKER_IMAGE_NAME | Full image name | Yes |
| ZAP_VISUALIZER_DATABASE_PASSWORD | PostgreSQL password | Yes |
| RAILS_MASTER_KEY | From config/master.key | Auto |
| MOCK_NOSTR | Use mock data | No (true for MVP) |
