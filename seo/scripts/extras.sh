#!/bin/bash
set -u
EX=/root/exports/seo
H="Host: bobrovylog.ru"
B="http://127.0.0.1"

echo "=== robots.txt ==="
curl -sS -H "$H" "$B/robots.txt" -o "$EX/robots.txt" -w "robots: %{http_code}\n"
head -5 "$EX/robots.txt"

echo "=== главная для счётчиков ==="
curl -sS -H "$H" "$B/" -o /tmp/home-seo.html -w "home: %{http_code}\n"

{
  echo "=== Yandex Metrika ==="
  grep -oE 'mc\.yandex\.ru/(metrika/tag\.js|watch/[0-9]+)' /tmp/home-seo.html | sort -u
  grep -oE 'ym\([0-9]+' /tmp/home-seo.html | sort -u | head -3
  echo ""
  echo "=== Top.Mail.Ru ==="
  grep -oE 'top-fwz1\.mail\.ru[^"'"'"' ]*' /tmp/home-seo.html | sort -u | head -5
  grep -oE '_tmr\.push\(\{id: "[0-9]+"' /tmp/home-seo.html | sort -u | head -3
  echo ""
  echo "=== bitrix.info ==="
  grep -oE 'bitrix\.info/ba\.js' /tmp/home-seo.html | head -2
  echo ""
  echo "=== GA/GTM (если есть) ==="
  grep -oiE 'googletagmanager|gtag\(|UA-[0-9-]+|G-[A-Z0-9]+' /tmp/home-seo.html | sort -u | head -5
  echo "(пусто = нет)"
} > "$EX/counters.txt"
cat "$EX/counters.txt"

echo "=== DNS TXT ==="
/opt/php-8.3.37/bin/php -r '$r=dns_get_record("bobrovylog.ru", DNS_TXT); foreach($r as $x){echo $x["txt"],PHP_EOL;}' 2>/dev/null > "$EX/dns-txt.txt"
cat "$EX/dns-txt.txt"

echo "=== EN-версии (ключевые страницы) ==="
: > "$EX/en-versions.txt"
for u in "/?lng=en" "/news/?lng=en" "/services/?lng=en" "/raspisanie/?lng=en" "/about/?lng=en"; do
  t=$(curl -sS -L -H "$H" "$B$u" | grep -oE '<title>[^<]*</title>' | head -1)
  echo "$u -> $t" >> "$EX/en-versions.txt"
done
cat "$EX/en-versions.txt"

echo "=== icon/feed ==="
{
  for u in /favicon.ico /apple-touch-icon.png /site.webmanifest /news/rss/ "/bitrix/rss.php?TYPE=rss2&amp;IID=4" ; do
    echo -n "$u: "; curl -sS -o /dev/null -w "%{http_code} %{content_type}\n" -H "$H" "$B$u"
  done
} > "$EX/icons-feeds.txt"
cat "$EX/icons-feeds.txt"
