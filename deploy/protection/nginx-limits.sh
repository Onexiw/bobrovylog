#!/bin/bash
set -u
B=/root/backup-nginx-protect-20261202; mkdir -p "$B"
cp -a /etc/nginx/nginx.conf "$B/nginx.conf"
cp -a /etc/nginx/bx/site_avaliable/ssl.s1.conf "$B/ssl.s1.conf"
cp -a /etc/nginx/bx/site_avaliable/ssl.s2.conf "$B/ssl.s2.conf"
cp -a /etc/nginx/bx/site_avaliable/s1.conf "$B/s1.conf"
cp -a /etc/nginx/bx/site_avaliable/s2.conf "$B/s2.conf"
echo "бэкап: $B"

echo "=== 1) зоны лимитов в http{} ==="
if ! grep -q "zone=req_ip" /etc/nginx/nginx.conf; then
  python3 - <<'PY'
p = "/etc/nginx/nginx.conf"
s = open(p, encoding="utf-8").read()
anchor = "include bx/settings/*.conf;"
add = anchor + """

    # DSH: защита от флуда/ботов (02.12.2026)
    limit_req_zone $binary_remote_addr zone=req_ip:10m rate=20r/s;
    limit_conn_zone $binary_remote_addr zone=conn_ip:10m;
    limit_req_status 429;
    limit_conn_status 429;
    client_body_timeout 20s;
    client_header_timeout 15s;
    send_timeout 30s;"""
assert anchor in s, "anchor not found"
s = s.replace(anchor, add, 1)
open(p, "w", encoding="utf-8").write(s)
print("nginx.conf: зоны добавлены")
PY
fi

echo "=== 2) лимиты в server-блоки ==="
python3 - <<'PY'
import re
files = {
 "/etc/nginx/bx/site_avaliable/ssl.s1.conf": "    limit_req zone=req_ip burst=40 nodelay;\n    limit_conn conn_ip 40;\n",
 "/etc/nginx/bx/site_avaliable/ssl.s2.conf": "    limit_req zone=req_ip burst=40 nodelay;\n    limit_conn conn_ip 40;\n",
 "/etc/nginx/bx/site_avaliable/s1.conf": "    limit_req zone=req_ip burst=40 nodelay;\n    limit_conn conn_ip 40;\n",
 "/etc/nginx/bx/site_avaliable/s2.conf": "    limit_req zone=req_ip burst=40 nodelay;\n    limit_conn conn_ip 40;\n",
}
for p, add in files.items():
    s = open(p, encoding="utf-8").read()
    if "limit_req zone=req_ip" in s:
        print("уже есть:", p); continue
    # вставляем после строки http2 on; или после listen ...;
    m = re.search(r"^.*http2 on;.*$", s, re.M) or re.search(r"^\s*listen [^;]+;.*$", s, re.M)
    assert m, "anchor not found in " + p
    s = s[:m.end()] + "\n" + add + s[m.end():]
    open(p, "w", encoding="utf-8").write(s)
    print("добавлено:", p)
PY

echo "=== 3) проверка и reload ==="
nginx -t 2>&1 | tail -3 || { echo "CONFIG FAIL — откат"; cp -a "$B"/nginx.conf /etc/nginx/nginx.conf; cp -a "$B"/ssl.s1.conf /etc/nginx/bx/site_avaliable/ssl.s1.conf; cp -a "$B"/ssl.s2.conf /etc/nginx/bx/site_avaliable/ssl.s2.conf; exit 1; }
systemctl reload nginx && echo RELOADED
sleep 2

echo "=== 4) проверки ==="
for u in / /news/ /raspisanie/ /services/ /about/ /bitrix/admin/; do echo -n "$u: "; curl -sS -o /dev/null -w "%{http_code}\n" -H "Host: bobrovylog.ru" "http://127.0.0.1$u"; done
echo -n "https: "; curl -sS -k -o /dev/null -w "%{http_code}\n" --resolve bobrovylog.ru:443:127.0.0.1 https://bobrovylog.ru/
echo -n "ALPN: "; echo | LD_LIBRARY_PATH=/opt/openssl11/lib /opt/openssl11/bin/openssl s_client -alpn h2 -connect 127.0.0.1:443 -servername bobrovylog.ru 2>/dev/null | grep -i "ALPN protocol" | head -1
echo "=== бурст-тест (30 запросов подряд с одного IP) ==="
codes=$(for i in $(seq 1 30); do curl -sS -o /dev/null -w "%{http_code} " -H "Host: bobrovylog.ru" "http://127.0.0.1/"; done)
echo "$codes" | tr ' ' '\n' | sort | uniq -c
echo "=== новые ошибки ==="
tail -3 /var/log/nginx/default_error.log 2>/dev/null
/usr/local/bin/dsh-health.sh; tail -1 /var/log/dsh-health.log
