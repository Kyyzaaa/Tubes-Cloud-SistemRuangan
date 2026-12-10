#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Deploy Aplikasi SistemRuangan (ROMENA) di Ubuntu 24.04 VM
# Jalankan setelah file /var/www/sistemruangan/.env terisi:
#   sudo bash /var/www/sistemruangan/deploy/deploy-app.sh
# Tambahkan argumen --migrate hanya di vm-web-1 saat pertama kali deploy:
#   sudo bash /var/www/sistemruangan/deploy/deploy-app.sh --migrate --seed
# ==============================================================================

APP_DIR="/var/www/sistemruangan"
RUN_MIGRATE=false
RUN_SEED=false

for arg in "$@"; do
  case "$arg" in
    --migrate) RUN_MIGRATE=true ;;
    --seed) RUN_SEED=true ;;
  esac
done

if [[ ! -f "$APP_DIR/.env" ]]; then
  echo "ERROR: File $APP_DIR/.env belum ada!"
  echo "Salin dulu dari $APP_DIR/deploy/.env.production.example lalu isi kredensial Azure MySQL & APP_KEY."
  exit 1
fi

cd "$APP_DIR"

echo "[1/6] Install dependency PHP (Composer)..."
COMPOSER_ALLOW_SUPERUSER=1 composer install --no-dev --optimize-autoloader --no-interaction

echo "[2/6] Install dependency frontend & build Vite..."
npm ci
npm run build

echo "[3/6] Pasang konfigurasi Nginx..."
cp "$APP_DIR/deploy/nginx/sistemruangan.conf" /etc/nginx/sites-available/sistemruangan
ln -sf /etc/nginx/sites-available/sistemruangan /etc/nginx/sites-enabled/sistemruangan
rm -f /etc/nginx/sites-enabled/default
nginx -t

echo "[4/6] Set permission storage & cache..."
chown -R www-data:www-data "$APP_DIR"
chmod -R 775 "$APP_DIR/storage" "$APP_DIR/bootstrap/cache"

if [[ "$RUN_MIGRATE" == true ]]; then
  echo "[5/6] Menjalankan migrasi database..."
  sudo -u www-data php artisan migrate --force
  if [[ "$RUN_SEED" == true ]]; then
    echo "      Menjalankan database seeder..."
    sudo -u www-data php artisan db:seed --force
  fi
else
  echo "[5/6] Melewati migrasi database (gunakan --migrate di vm-web-1 jika perlu)."
fi

echo "[6/6] Optimasi cache Laravel & reload Nginx..."
sudo -u www-data php artisan optimize:clear
sudo -u www-data php artisan config:cache
sudo -u www-data php artisan route:cache
sudo -u www-data php artisan view:cache
systemctl reload php8.3-fpm
systemctl reload nginx

echo ""
echo "=== Deployment Selesai! ==="
echo "Uji lokal di VM dengan: curl -i http://127.0.0.1/server-info"
