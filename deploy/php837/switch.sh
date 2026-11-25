#!/bin/bash
set -u
BACKUP=/root/backup-switch-php837-20261125
TS=$(date +%Y%m%d-%H%M%S)
SITE=/etc/nginx/bx/site_avaliable
mkdir -p "$BACKUP"
echo "=== бэкап ==="
for f in s1.conf ssl.s1.conf s2.conf ssl.s2.conf; do cp -a "$SITE/$f" "$BACKUP/$f.$TS"; done
cp -a /etc/crontab "$BACKUP/crontab.$TS"
cp -a /var/spool/cron/bitrix "$BACKUP/cron-bitrix.$TS"
cp -a /usr/local/bin/dsh-health.sh "$BACKUP/dsh-health.sh.$TS"
echo "ok: $BACKUP"

echo "=== baseline ==="
BASE=/tmp/base-before-837.txt; : > "$BASE"
for u in / /raspisanie/ /services/ /news/ /about/ /bitrix/admin/ /local/templates/bobrovy_log_multilang/template_styles.css; do
  echo "$(curl -sS -o /dev/null -w "%{http_code}" -H "Host: bobrovylog.ru" "http://127.0.0.1$u") $u" >> "$BASE"
done
cat "$BASE"

echo "=== переключаем nginx на 9005 ==="
for f in s1.conf ssl.s1.conf s2.conf ssl.s2.conf; do sed -i 's/127\.0\.0\.1:9004/127.0.0.1:9005/g' "$SITE/$f"; done
grep -h "fastcgi_pass" "$SITE"/s1.conf "$SITE"/ssl.s1.conf "$SITE"/s2.conf "$SITE"/ssl.s2.conf
if nginx -t >/tmp/nginx-837.log 2>&1; then
  systemctl restart nginx && echo NGINX_RESTARTED
else
  echo FAIL; tail -3 /tmp/nginx-837.log
  for f in s1.conf ssl.s1.conf s2.conf ssl.s2.conf; do cp -a "$BACKUP/$f.$TS" "$SITE/$f"; done
  exit 1
fi
sleep 3

echo "=== версия через веб ==="
cat > /home/bitrix/www/_v837.php <<'PHP'
<?php echo "PHP=".PHP_VERSION." upload_progress=".var_export((bool)ini_get('session.upload_progress.enabled'),true)." strict=".ini_get("session.use_strict_mode")."\n";
PHP
chown bitrix:bitrix /home/bitrix/www/_v837.php
curl -sS -H "Host: bobrovylog.ru" "http://127.0.0.1/_v837.php"
rm -f /home/bitrix/www/_v837.php

echo "=== сравнение кодов ==="
diff_n=0
while read -r code u; do
  new=$(curl -sS -o /dev/null -w "%{http_code}" -H "Host: bobrovylog.ru" "http://127.0.0.1$u")
  [ "$code" != "$new" ] && { echo "DIFF $u: $code -> $new"; diff_n=$((diff_n+1)); }
done < "$BASE"
echo "расхождений: $diff_n"

echo "=== cron на 8.3.37 ==="
sed -i 's#/opt/php-8.3.36/bin/php -c /opt/php-8.3.36/etc/php.ini#/opt/php-8.3.37/bin/php -c /opt/php-8.3.37/etc/php.ini#g' /etc/crontab /var/spool/cron/bitrix
grep -n "cron_events" /etc/crontab /var/spool/cron/bitrix

echo "=== health: мониторим php837 ==="
sed -i 's/php836-fpm/php837-fpm/g' /usr/local/bin/dsh-health.sh
grep -n "for s in" /usr/local/bin/dsh-health.sh

echo "=== проверки ==="
for u in / /raspisanie/ /services/ /news/ /about/ /bitrix/admin/; do echo -n "$u: "; curl -sS -o /dev/null -w "%{http_code}\n" -H "Host: bobrovylog.ru" "http://127.0.0.1$u"; done
echo -n "https: "; curl -sS -k -o /dev/null -w "%{http_code}\n" --resolve bobrovylog.ru:443:127.0.0.1 https://bobrovylog.ru/
echo -n "ALPN: "; echo | LD_LIBRARY_PATH=/opt/openssl11/lib /opt/openssl11/bin/openssl s_client -alpn h2 -connect 127.0.0.1:443 -servername bobrovylog.ru 2>/dev/null | grep -i "ALPN protocol" | head -1
tail -300 /var/log/nginx/default_access.log | awk '$8 ~ /^5/ {print $8,$9,$10}' | tail -3
/usr/local/bin/dsh-health.sh; tail -1 /var/log/dsh-health.log
