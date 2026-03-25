#!/bin/bash
# start.sh - Complete startup script

set -e

echo "🚀 Starting Vulnerable Apps Docker Environment..."

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Check prerequisites
echo "Checking prerequisites..."
command -v docker >/dev/null 2>&1 || { echo -e "${RED}Docker is required but not installed.${NC}" >&2; exit 1; }
command -v docker-compose >/dev/null 2>&1 || { echo -e "${RED}Docker Compose is required but not installed.${NC}" >&2; exit 1; }

# Check Docker daemon
docker info >/dev/null 2>&1 || { echo -e "${RED}Docker daemon is not running.${NC}" >&2; exit 1; }

echo -e "${GREEN}✅ Prerequisites satisfied${NC}"

# Create necessary directories
echo "Creating directories..."
mkdir -p logs/{nginx,node,python,php,mysql}
mkdir -p uploads
mkdir -p backups

# Set permissions
chmod 755 uploads

# Generate random secrets if not exists
if [ ! -f .env ]; then
    echo "Generating .env file..."
    cat > .env << EOF
# Auto-generated secrets
SESSION_SECRET=$(openssl rand -base64 32)
SECRET_KEY=$(openssl rand -base64 32)
MYSQL_ROOT_PASSWORD=$(openssl rand -base64 16)
MYSQL_PASSWORD=$(openssl rand -base64 16)
EOF
    echo -e "${YELLOW}⚠️  Generated new secrets in .env file${NC}"
fi

# Build images
echo "Building Docker images..."
docker-compose build --parallel

# Start services
echo "Starting services..."
docker-compose up -d

# Wait for health checks
echo "Waiting for services to be healthy..."
sleep 15

# Run health check
echo "Running health check..."
./scripts/healthcheck.sh

# Print access information
echo ""
echo -e "${GREEN}✅ All services are running!${NC}"
echo ""
echo "Access URLs:"
echo "  🌐 Main Entry:        http://localhost"
echo "  📦 Node.js App:       http://localhost/node/"
echo "  🐍 Python App:        http://localhost/python/"
echo "  🐘 PHP App:           http://localhost/php/"
echo "  🗄️  phpMyAdmin:        http://localhost:8081"
echo "  📊 Redis Commander:   http://localhost:8082"
echo ""
echo "Monitoring:"
echo "  📈 Prometheus:        http://localhost:9090"
echo "  📉 Grafana:           http://localhost:3000 (admin/admin)"
echo "  🔍 cAdvisor:          http://localhost:8080"
echo ""
echo "Useful commands:"
echo "  View logs:      docker-compose logs -f"
echo "  Stop services:  docker-compose down"
echo "  Enter container: docker exec -it vulnerable-node sh"
echo "  Backup data:    ./scripts/backup.sh"
echo ""
echo -e "${YELLOW}⚠️  WARNING: This application contains intentional vulnerabilities!${NC}"
echo -e "${YELLOW}   Do not expose to the internet or use in production!${NC}"