# nginx/Dockerfile
FROM nginx:1.24-alpine

# Install curl for healthchecks
RUN apk add --no-cache curl

# Remove default configuration
RUN rm /etc/nginx/conf.d/default.conf

# Copy custom configurations
COPY nginx.conf /etc/nginx/nginx.conf
COPY sites/ /etc/nginx/conf.d/

# Create necessary directories
RUN mkdir -p /var/www/uploads /var/log/nginx

# Set permissions
RUN chown -R nginx:nginx /var/www/uploads /var/log/nginx

# Healthcheck
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD curl -f http://localhost/ || exit 1

EXPOSE 80 443

CMD ["nginx", "-g", "daemon off;"]