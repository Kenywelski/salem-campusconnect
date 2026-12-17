#!/usr/bin/env bash
set -euo pipefail

PORT="${PORT:-8080}"

# Configure Apache to listen on Railway's assigned $PORT
sed -i "s/^Listen .*/Listen ${PORT}/" /etc/apache2/ports.conf
sed -i "s/<VirtualHost \*:.*>/<VirtualHost *:${PORT}>/g" /etc/apache2/sites-available/000-default.conf

# Ensure writable storage/cache directories
mkdir -p storage/framework/cache/data storage/framework/sessions storage/framework/views storage/logs bootstrap/cache
chown -R www-data:www-data storage bootstrap/cache

# Cache configuration & routes for production speed
php artisan config:clear
if [ -n "${APP_KEY:-}" ]; then
    php artisan config:cache
    php artisan route:cache
fi

# Optionally run Supabase PostgreSQL migrations on container startup
if [ "${RUN_MIGRATIONS:-true}" = "true" ]; then
    echo "[entrypoint] Running Laravel migrations against Supabase PostgreSQL..."
    php artisan migrate --force
fi

if [ "${RUN_SEED:-false}" = "true" ]; then
    echo "[entrypoint] Seeding CampusConnect database..."
    php artisan db:seed --force
fi

echo "[entrypoint] Starting CampusConnect Laravel API on port ${PORT}..."
exec apache2-foreground
