#!/bin/bash
set -u
EX=/root/exports/seo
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
" 2>/dev/null | sed -e 's/[[:space:]]*$//' | sort -u
} > "$EX/db-urls.txt"
cat "$EX/db-urls.txt" "$EX/static-urls.txt" "$EX/list-urls.txt" | sed -e 's/[[:space:]]*$//' | sort -u > "$EX/all-urls.txt"
wc -l "$EX/db-urls.txt" "$EX/all-urls.txt"
