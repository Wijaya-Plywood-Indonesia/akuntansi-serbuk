#!/bin/sh
set -e
cd /var/www/html
if [ "$1" = "php-fpm" ]; then
  until php -r 'try{new PDO("mysql:host=".getenv("DB_HOST").";port=".getenv("DB_PORT"),getenv("DB_USERNAME"),getenv("DB_PASSWORD"));}catch(Throwable $e){exit(1);}' 2>/dev/null; do
    echo "menunggu database..."; sleep 3
  done
  php artisan migrate --force
  php artisan optimize
  php artisan filament:optimize || true
fi
exec "$@"
