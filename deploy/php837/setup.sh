#!/bin/bash
set -u
P=/opt/php-8.3.37
OLD=/opt/php-8.3.36
mkdir -p "$P/etc/php.d" /var/log/php837 /run/php837
chown bitrix:bitrix /var/log/php837 2>/dev/null || true

echo "=== php.ini и расширения ==="
cp -a "$OLD/etc/php.ini" "$P/etc/php.ini"
cp -a "$OLD/etc/php.d/." "$P/etc/php.d/"
grep -rl "/opt/php-8.3.36/" "$P/etc/php.d/" | xargs -r sed -i 's#/opt/php-8.3.36/#/opt/php-8.3.37/#g'
sed -i 's#/var/log/php836/#/var/log/php837/#g' "$P/etc/php.d/00-local-paths.ini" 2>/dev/null || true

echo "=== php-fpm ==="
cp -a "$OLD/etc/php-fpm.conf" "$P/etc/php-fpm.conf"
cp -a "$OLD/etc/php-fpm.d/www.conf" "$P/etc/php-fpm.d/www.conf"
sed -i 's#/opt/php-8.3.36/#/opt/php-8.3.37/#g; s#/var/run/php836/#/var/run/php837/#g; s#/var/log/php836/#/var/log/php837/#g' \
  "$P/etc/php-fpm.conf" "$P/etc/php-fpm.d/www.conf"
sed -i 's/^listen = .*/listen = 127.0.0.1:9005/' "$P/etc/php-fpm.d/www.conf"
grep -E "^listen|^pm =|save_path" "$P/etc/php-fpm.d/www.conf" | head -5
"$P/sbin/php-fpm" -t -y "$P/etc/php-fpm.conf" 2>&1 | tail -2

echo "=== systemd unit ==="
sed 's#/opt/php-8.3.36#/opt/php-8.3.37#g; s#php836#php837#g; s#php836-fpm#php837-fpm#g' \
  /etc/systemd/system/php836-fpm.service > /etc/systemd/system/php837-fpm.service
grep -E "ExecStart|PIDFile|RuntimeDirectory|Description" /etc/systemd/system/php837-fpm.service
systemctl daemon-reload
systemctl enable --now php837-fpm 2>&1 | tail -2
sleep 3
systemctl is-active php837-fpm
ss -ltnp 2>/dev/null | grep 9005 || echo "9005 не слушается"

echo "=== тестовый vhost :8081 (staging) ==="
sed 's#9004#9005#' /etc/nginx/bx/site_enabled/php836-check.conf > /etc/nginx/bx/site_enabled/php837-check.conf
sed -i 's#listen 127.0.0.1:8080#listen 127.0.0.1:8081#' /etc/nginx/bx/site_enabled/php837-check.conf
nginx -t 2>&1 | tail -2 || exit 1
systemctl reload nginx && echo NGINX_RELOADED
sleep 2

echo "=== проба ==="
cat > /home/bitrix/stage/_php837.php <<'PHP'
<?php echo "PHP=".PHP_VERSION." upload_progress=".var_export((bool)ini_get('session.upload_progress.enabled'),true)." strict=".ini_get('session.use_strict_mode')."\n";
echo "opcache=".(function_exists('opcache_get_status')?'yes':'no')." modules=".count(get_loaded_extensions())."\n";
$c=@file_get_contents('https://www.php.net/releases/index.php?json');
echo "https=".($c===false?'FAIL':'OK')."\n";
PHP
chown bitrix:bitrix /home/bitrix/stage/_php837.php
curl -sS -H "Host: stage.bobrovylog.ru" "http://127.0.0.1:8081/_php837.php"
rm -f /home/bitrix/stage/_php837.php
for u in / /raspisanie/ /services/ /news/ /about/ /bitrix/admin/; do echo -n "stage $u: "; curl -sS -o /dev/null -w "%{http_code}\n" -H "Host: stage.bobrovylog.ru" "http://127.0.0.1:8081$u"; done
