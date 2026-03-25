#!/bin/bash
# scripts/healthcheck.sh

echo "=== Health Check Report ==="
echo "Time: $(date)"
echo ""

# Check Nginx
if curl -s http://localhost/health > /dev/null; then
    echo "✅ Nginx: Healthy"
else
    echo "❌ Nginx: Unhealthy"
fi

# Check Node.js
if curl -s http://localhost/node/health > /dev/null; then
    echo "✅ Node.js: Healthy"
else
    echo "❌ Node.js: Unhealthy"
fi

# Check Python
if curl -s http://localhost/python/health > /dev/null; then
    echo "✅ Python: Healthy"
else
    echo "❌ Python: Unhealthy"
fi

# Check PHP
if curl -s http://localhost/php/health.php > /dev/null; then
    echo "✅ PHP: Healthy"
else
    echo "❌ PHP: Unhealthy"
fi

# Check MySQL
if docker exec vulnerable-mysql mysqladmin ping -h localhost -u root -proot_password_change_me > /dev/null 2>&1; then
    echo "✅ MySQL: Healthy"
else
    echo "❌ MySQL: Unhealthy"
fi

# Check Redis
if docker exec vulnerable-redis redis-cli ping > /dev/null 2>&1; then
    echo "✅ Redis: Healthy"
else
    echo "❌ Redis: Unhealthy"
fi

echo ""
echo "=== Container Status ==="
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

echo ""
echo "=== Resource Usage ==="
docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}"