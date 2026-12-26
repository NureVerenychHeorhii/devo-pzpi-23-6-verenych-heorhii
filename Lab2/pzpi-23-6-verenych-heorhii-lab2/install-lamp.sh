#!/usr/bin/env bash
# Розгортання LAMP і OpenCart 3.0.3.8 на Debian GNU/Linux 12 (arm64).
# Запуск: sudo DB_PASSWORD='...' ./install-lamp.sh
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
DB_NAME=opencart
DB_USER=${DB_USER:-Lv-2026DevOps}
: "${DB_PASSWORD:?Задайте DB_PASSWORD}"
WORK=/root/opencart_install
WEB=/var/www/html/opencart
OC=3.0.3.8

echo '== 1. Система та залежності'
apt-get update -q
apt-get upgrade -yq
apt-get install -yq lsb-release ca-certificates apt-transport-https gnupg2 zlib1g unzip curl wget
mkdir -p "$WORK" && cd "$WORK"

echo '== 2. СУБД (MariaDB: пакетів mysql-server для arm64 немає)'
apt-get install -yq mariadb-server
systemctl enable --now mariadb.service
mariadb <<SQL
ALTER USER 'root'@'localhost' IDENTIFIED VIA unix_socket OR mysql_native_password USING PASSWORD('${DB_PASSWORD}');
DELETE FROM mysql.global_priv WHERE User='';
DROP DATABASE IF EXISTS test;
CREATE USER IF NOT EXISTS '${DB_USER}'@'localhost' IDENTIFIED BY '${DB_PASSWORD}';
GRANT ALL PRIVILEGES ON ${DB_NAME}.* TO '${DB_USER}'@'localhost';
CREATE DATABASE IF NOT EXISTS ${DB_NAME} CHARACTER SET utf8 COLLATE utf8_bin;
FLUSH PRIVILEGES;
SQL

echo '== 3. Apache2'
apt-get install -yq apache2 apache2-utils
systemctl enable apache2
cp /etc/apache2/apache2.conf "/etc/apache2/apache2.conf-$(date +%y%m%d%H%M)"
sed -i 's/AllowOverride None/AllowOverride All/g' /etc/apache2/apache2.conf

echo '== 4. PHP 7.3 (репозиторій packages.sury.org)'
curl -fsSLo /usr/share/keyrings/sury-php.gpg https://packages.sury.org/php/apt.gpg
echo "deb [signed-by=/usr/share/keyrings/sury-php.gpg] https://packages.sury.org/php/ $(lsb_release -sc) main" > /etc/apt/sources.list.d/sury-php.list
apt-get update -q
apt-get install -yq php7.3 php7.3-common php7.3-cli php7.3-fpm php7.3-opcache php7.3-gd php7.3-mysql \
  php7.3-curl php7.3-intl php7.3-xsl php7.3-mbstring php7.3-zip php7.3-bcmath php7.3-soap php7.3-ldap \
  php7.3-odbc php7.3-xml php7.3-xmlrpc php7.3-snmp php7.3-mcrypt libapache2-mod-php7.3
a2enmod proxy_fcgi setenvif rewrite
a2enconf php7.3-fpm
# Поки ввімкнено mod_php, Apache не передає запити до PHP-FPM
a2dismod php7.3
systemctl enable --now php7.3-fpm
systemctl restart apache2

echo '== 5. OpenCart'
wget -cq "https://github.com/opencart/opencart/releases/download/${OC}/opencart-${OC}.zip"
unzip -qo "opencart-${OC}.zip" -d src
UP=$(find src -maxdepth 2 -type d -name 'upload*' | head -n 1)
if [ ! -d "$WEB" ]; then cp -r "$UP" "$WEB"; fi
cp -n "$WEB/config-dist.php" "$WEB/config.php"
cp -n "$WEB/admin/config-dist.php" "$WEB/admin/config.php"
chown -R www-data:www-data "$WEB"
chmod -R 755 "$WEB"
apt-get autoremove -yq
echo '== Готово. Далі: http://<IP>/opencart/install/index.php'
