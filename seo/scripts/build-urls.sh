#!/bin/bash
set -u
EX=/root/exports/seo
mkdir -p "$EX"

echo "=== 1) URL из БД (все годы, активные) ==="
{
mysql -N --batch -e "
SELECT CONCAT('/news/', CODE, '/') FROM sitemanager.b_iblock_element WHERE IBLOCK_ID=4 AND ACTIVE='Y' AND CODE<>'';
SELECT CONCAT('/events/', CODE, '/') FROM sitemanager.b_iblock_element WHERE IBLOCK_ID=6 AND ACTIVE='Y' AND CODE<>'';
SELECT CONCAT('/qna/', CODE, '/') FROM sitemanager.b_iblock_element WHERE IBLOCK_ID=13 AND ACTIVE='Y' AND CODE<>'';
SELECT CONCAT('/services/', CODE, '/') FROM sitemanager.b_iblock_element WHERE IBLOCK_ID=2 AND ACTIVE='Y' AND CODE<>'';
SELECT CONCAT('/services/', CODE, '/') FROM sitemanager.b_iblock_element WHERE IBLOCK_ID=3 AND ACTIVE='Y' AND CODE<>'';
SELECT CONCAT('/konkursi/', CODE, '/') FROM sitemanager.b_iblock_element WHERE IBLOCK_ID=17 AND ACTIVE='Y' AND CODE<>'';
SELECT CONCAT('/jobs/', CODE, '/') FROM sitemanager.b_iblock_element WHERE IBLOCK_ID=19 AND ACTIVE='Y' AND CODE<>'';
SELECT CONCAT('/tenders-ended/', IFNULL(CONCAT(s.CODE,'/'),''), e.CODE, '/') FROM sitemanager.b_iblock_element e LEFT JOIN sitemanager.b_iblock_section s ON s.ID=e.IBLOCK_SECTION_ID WHERE e.IBLOCK_ID=18 AND e.ACTIVE='Y' AND e.CODE<>'';
" 2>/dev/null | sed 's/ //g' | sort -u
} > "$EX/db-urls.txt"
wc -l "$EX/db-urls.txt"

echo "=== 2) статические страницы (каталоги с index.php) ==="
{
echo "/"
find /home/bitrix/www -maxdepth 1 -mindepth 1 -type d -printf '%f\n' 2>/dev/null | while read -r d; do
  case "$d" in bitrix|upload|local|include|lib|images|karta|karta-2|_photo|site_*|market|marketplace|mir|table|temper|testing|buy) : ;; esac
  if [ -f "/home/bitrix/www/$d/index.php" ]; then echo "/$d/"; fi
done
# второй уровень (about/webcam и т.п.)
find /home/bitrix/www -maxdepth 2 -mindepth 2 -type f -name index.php -printf '%h\n' 2>/dev/null | sed 's#/home/bitrix/www##; s#$#/#' | grep -vE '^/(bitrix|local|upload|include|lib|search)/' 
} > "$EX/static-urls.txt"
sort -u "$EX/static-urls.txt" -o "$EX/static-urls.txt"
wc -l "$EX/static-urls.txt"

echo "=== 3) листинги с пагинацией ==="
: > "$EX/list-urls.txt"
for base in /news/ /events/ /qna/ /tenders-ended/ /jobs/ /konkursi/ /services/; do
  echo "$base" >> "$EX/list-urls.txt"
  for p in $(seq 2 20); do
    code=$(curl -sS -o /tmp/lp.html -w "%{http_code}" -H "Host: bobrovylog.ru" "http://127.0.0.1${base}?PAGEN_1=$p")
    [ "$code" != "200" ] && break
    grep -q 'news_page\|tenders\|qna' /tmp/lp.html || break
    echo "${base}?PAGEN_1=$p" >> "$EX/list-urls.txt"
  done
done
sort -u "$EX/list-urls.txt" -o "$EX/list-urls.txt"
wc -l "$EX/list-urls.txt"

echo "=== 4) объединённый список ==="
cat "$EX/db-urls.txt" "$EX/static-urls.txt" "$EX/list-urls.txt" | sed 's/[[:space:]]*$//' | sort -u > "$EX/all-urls.txt"
wc -l "$EX/all-urls.txt"
