#!/usr/bin/env bash
# Завершальні дії після вебінсталяції OpenCart. Запуск: sudo ./finish-opencart.sh
set -euo pipefail
WEB=/var/www/html/opencart
STORAGE=/var/www/opencart-storage

# Каталог інсталятора дозволяє перевстановити магазин, тому його видаляють
rm -rf "$WEB/install"

# Службові файли (сесії, журнали, кеш) виносяться за межі вебкаталогу
if [ -d "$WEB/system/storage" ]; then
  mv "$WEB/system/storage" "$STORAGE"
  sed -i "s#^define('DIR_STORAGE'.*#define('DIR_STORAGE', '$STORAGE/');#" "$WEB/config.php" "$WEB/admin/config.php"
fi

# Конфігурацію з паролем бази читає лише вебсервер
chown -R www-data:www-data "$WEB" "$STORAGE"
chmod 640 "$WEB/config.php" "$WEB/admin/config.php"
