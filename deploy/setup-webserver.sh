#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Setup Web Server Ubuntu 24.04 LTS (Nginx + PHP 8.3-FPM + Composer + Node 22)
# Jalankan di vm-web-1 dan vm-web-2:
#   sudo bash setup-webserver.sh
# ==============================================================================

if [[ $EUID -ne 0 ]]; then
  echo "Jalankan script ini dengan sudo: sudo bash $0"
  exit 1
fi

echo "[0/5] Menyiapkan 2GB swap (mencegah OOM saat composer/vite build di VM 1GB RAM)..."
if [[ ! -f /swapfile ]]; then
  fallocate -l 2G /swapfile
  chmod 600 /swapfile
  mkswap /swapfile
  swapon /swapfile
  echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

echo "[1/5] Update sistem dan install dependency dasar..."
apt-get update -y
apt-get install -y curl git unzip ca-certificates lsb-release gnupg mysql-client

echo "[2/5] Install Nginx dan PHP 8.3 + ekstensi Laravel 12..."
apt-get install -y \
  nginx \
  php8.3-fpm \
  php8.3-cli \
  php8.3-mysql \
  php8.3-mbstring \
  php8.3-xml \
  php8.3-bcmath \
  php8.3-curl \
  php8.3-zip \
  php8.3-intl \
  php8.3-gd

echo "[3/5] Install Composer..."
if ! command -v composer >/dev/null 2>&1; then
  curl -sS https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin --filename=composer
fi

echo "[4/5] Install Node.js 22 LTS (untuk Vite 7)..."
if ! command -v node >/dev/null 2>&1; then
  curl -fsSL https://deb.nodesource.com/setup_22.x | bash -
  apt-get install -y nodejs
fi

echo "[5/5] Aktifkan service Nginx dan PHP 8.3-FPM..."
systemctl enable --now php8.3-fpm
systemctl enable --now nginx

mkdir -p /var/www/sistemruangan
chown -R www-data:www-data /var/www/sistemruangan

echo ""
echo "=== Setup Web Server Selesai! ==="
php -v | head -n 1
composer --version
node -v
nginx -v
