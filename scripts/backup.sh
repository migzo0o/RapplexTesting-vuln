#!/bin/bash
# scripts/backup.sh

BACKUP_DIR="/backups/$(date +%Y%m%d_%H%M%S)"
mkdir -p $BACKUP_DIR

echo "Starting backup to $BACKUP_DIR..."

# Backup MySQL
echo "Backing up MySQL..."
docker exec vulnerable-mysql mysqldump -u root -proot_password_change_me --all-databases > $BACKUP_DIR/mysql.sql

# Backup Redis
echo "Backing up Redis..."
docker exec vulnerable-redis redis-cli SAVE
docker cp vulnerable-redis:/data/dump.rdb $BACKUP_DIR/redis.rdb

# Backup application files
echo "Backing up application files..."
tar -czf $BACKUP_DIR/applications.tar.gz \
    -C ./node-app \
    --exclude=node_modules \
    --exclude=uploads \
    .

# Backup logs
echo "Backing up logs..."
tar -czf $BACKUP_DIR/logs.tar.gz ./logs

# Cleanup old backups (keep last 7 days)
find /backups -type d -mtime +7 -exec rm -rf {} \;

echo "Backup completed: $BACKUP_DIR"