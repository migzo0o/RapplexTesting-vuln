# mysql/Dockerfile
FROM mysql:8.0

# Copy custom configuration
COPY my.cnf /etc/mysql/conf.d/

# Copy initialization script
COPY init.sql /docker-entrypoint-initdb.d/

EXPOSE 3306