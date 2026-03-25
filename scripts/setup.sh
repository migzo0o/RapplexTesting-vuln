#!/bin/bash
# scripts/setup.sh

echo "Setting up Docker Vulnerable Apps..."

# Create necessary directories
mkdir -p {nginx/{sites,ssl},node-app,python-app,php-app,mysql,redis,logs,uploads,backups,monitoring,secrets}

# Set permissions
chmod 755 nginx/ssl
chmod 600 secrets/* 2>/dev/null || true

# Generate SSL certificates (for development)
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout nginx/ssl/key.pem \
    -out nginx/ssl/cert.pem \
    -subj "/C=US/ST=State/L=City/O=Organization/CN=localhost"

# Copy environment file
cp .env.example .env

# Build and start containers
docker-compose build
docker-compose up -d

# Wait for services to be ready
echo "Waiting for services to be ready..."
sleep 10

# Initialize database
docker exec vulnerable-mysql mysql -u root -proot_password_change_me < mysql/init.sql

# Run health check
./scripts/healthcheck.sh

echo "Setup complete! Access the applications at:"
echo "  - Main: http://localhost"
echo "  - Node.js: http://localhost/node/"
echo "  - Python: http://localhost/python/"
echo "  - PHP: http://localhost/php/"
echo "  - phpMyAdmin: http://localhost:8081"
echo "  - Redis Commander: http://localhost:8082"