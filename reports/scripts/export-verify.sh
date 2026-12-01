#!/bin/bash
set -u
EX=/root/exports; mkdir -p "$EX"
echo "=== НОВОСТИ 2026 ==="
mysql -N --batch -e "
SELECT e.ID, e.CODE, REPLACE(REPLACE(e.NAME,'\t',' '),'\n',' '), COALESCE(p.VALUE,''), DATE_FORMAT(e.DATE_CREATE,'%Y-%m-%d'), COALESCE(e.ACTIVE_FROM,''), COALESCE((SELECT GROUP_CONCAT(pe.VALUE SEPARATOR ', ') FROM sitemanager.b_iblock_element_property tp JOIN sitemanager.b_iblock_property_enum pe ON pe.ID=tp.VALUE WHERE tp.IBLOCK_ELEMENT_ID=e.ID AND tp.IBLOCK_PROPERTY_ID=107),'')
FROM sitemanager.b_iblock_element e
LEFT JOIN sitemanager.b_iblock_element_property p ON p.IBLOCK_ELEMENT_ID=e.ID AND p.IBLOCK_PROPERTY_ID=88
WHERE e.IBLOCK_ID=4 AND e.ACTIVE='Y'
  AND ( (p.VALUE >= '2026-01-01' AND p.VALUE < '2027-01-01') OR e.DATE_CREATE >= '2026-01-01' )
ORDER BY COALESCE(NULLIF(p.VALUE,''), DATE(e.DATE_CREATE)) DESC, e.ID DESC;" > "$EX/news2026.tsv" 2>/dev/null
wc -l "$EX/news2026.tsv"

echo "=== СОБЫТИЯ 2026 ==="
mysql -N --batch -e "
SELECT e.ID, e.CODE, REPLACE(REPLACE(e.NAME,'\t',' '),'\n',' '), COALESCE(p.VALUE,''), DATE_FORMAT(e.DATE_CREATE,'%Y-%m-%d'), COALESCE(e.ACTIVE_FROM,'')
FROM sitemanager.b_iblock_element e
LEFT JOIN sitemanager.b_iblock_element_property p ON p.IBLOCK_ELEMENT_ID=e.ID AND p.IBLOCK_PROPERTY_ID=33
WHERE e.IBLOCK_ID=6 AND e.ACTIVE='Y'
  AND ( (p.VALUE >= '2026-01-01' AND p.VALUE < '2027-01-01') OR e.DATE_CREATE >= '2026-01-01' OR e.ACTIVE_FROM >= '2026-01-01' )
ORDER BY COALESCE(NULLIF(p.VALUE,''), DATE(e.DATE_CREATE)) DESC, e.ID DESC;" > "$EX/events2026.tsv" 2>/dev/null
wc -l "$EX/events2026.tsv"

echo "=== проверка URL ==="
python3 - "$EX" <<'PY'
import sys, subprocess, urllib.parse, os
ex = sys.argv[1]
def check(kind, fname):
    out = []
    with open(os.path.join(ex, fname), encoding='utf-8') as f:
        for line in f:
            line = line.rstrip('\n')
            if not line.strip(): continue
            parts = line.split('\t')
            eid, code, name = parts[0], parts[1], parts[2]
            url = '/%s/%s/' % (kind, urllib.parse.quote(code, safe='-_.~'))
            r = subprocess.run(['curl','-sS','-o','/dev/null','-w','%{http_code}',
                                '-H','Host: bobrovylog.ru','http://127.0.0.1'+url],
                               capture_output=True, text=True, timeout=30)
            status = r.stdout.strip() or 'ERR'
            out.append('\t'.join(parts + [url, status]))
    with open(os.path.join(ex, 'checked-'+fname), 'w', encoding='utf-8') as f:
        f.write('\n'.join(out) + '\n')
    ok = sum(1 for l in out if l.rsplit('\t',1)[-1] == '200')
    bad = [(l.split('\t')[0], l.rsplit('\t',1)[-1], l.split('\t')[-2]) for l in out if l.rsplit('\t',1)[-1] != '200']
    print(kind, 'всего', len(out), '200:', ok)
    for b in bad: print('  НЕ 200:', b)
check('news','news2026.tsv')
check('events','events2026.tsv')
PY
