# syntax=docker/dockerfile:1
FROM php:8.4-fpm-alpine AS php-base
COPY --from=mlocati/php-extension-installer /usr/bin/install-php-extensions /usr/local/bin/
RUN apk add --no-cache git unzip tini \
 && install-php-extensions pdo_mysql mbstring intl zip gd bcmath opcache exif \
 && rm -rf /tmp/*
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
WORKDIR /var/www/html

# ---- vendor (composer install) ----
FROM php-base AS vendor
COPY composer.json composer.lock ./
RUN composer install --no-dev --no-scripts --no-autoloader --prefer-dist --no-interaction

# ---- assets (vite build; theme filament butuh folder vendor) ----
FROM node:22-alpine AS assets
WORKDIR /var/www/html
COPY package.json package-lock.json* ./
RUN if [ -f package-lock.json ]; then npm ci; else npm install; fi
COPY . .
COPY --from=vendor /var/www/html/vendor ./vendor
RUN npm run build

# ---- app (php-fpm) ----
FROM php-base AS app
COPY docker/php/php.ini /usr/local/etc/php/conf.d/zz-app.ini
COPY docker/php/fpm-pool.conf /usr/local/etc/php-fpm.d/zz-pool.conf
COPY . .
COPY --from=vendor /var/www/html/vendor ./vendor
COPY --from=assets /var/www/html/public/build ./public/build
RUN rm -f bootstrap/cache/*.php public/hot \
 && mkdir -p storage/framework/cache storage/framework/sessions storage/framework/views storage/logs storage/app/public bootstrap/cache \
 && composer dump-autoload --optimize --no-dev --no-scripts \
 && BROADCAST_CONNECTION=log php artisan package:discover --ansi \
 && CACHE_STORE=array BROADCAST_CONNECTION=log php artisan filament:assets --ansi \
 && chown -R www-data:www-data storage bootstrap/cache
COPY docker/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh
ENTRYPOINT ["/sbin/tini", "--", "entrypoint.sh"]
CMD ["php-fpm"]

# ---- web (nginx, hanya file statis + proxy ke fpm) ----
FROM nginx:1.27-alpine AS web
COPY --from=app /var/www/html/public /var/www/html/public
RUN ln -sfn /var/www/html/storage/app/public /var/www/html/public/storage
COPY docker/nginx/default.conf.template /etc/nginx/templates/default.conf.template
