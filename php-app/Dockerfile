# php-app/Dockerfile
FROM php:8.1-fpm-alpine

# Install extensions and tools
RUN apk add --no-cache \
    mysql-client \
    curl \
    && docker-php-ext-install pdo_mysql mysqli

# Install Redis extension
RUN apk add --no-cache pcre-dev $PHPIZE_DEPS \
    && pecl install redis \
    && docker-php-ext-enable redis \
    && apk del pcre-dev $PHPIZE_DEPS

# Copy configuration
COPY php.ini /usr/local/etc/php/conf.d/custom.ini

# Create directories
RUN mkdir -p /var/www/html/uploads /var/log/php \
    && chown -R www-data:www-data /var/www/html

WORKDIR /var/www/html

# Copy application
COPY . .

# Set permissions
RUN chown -R www-data:www-data /var/www/html && \
    chmod -R 755 /var/www/html

EXPOSE 9000

CMD ["php-fpm"]