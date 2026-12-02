#!/bin/bash
set -u
echo "=== установка fail2ban ==="
yum -y --disablerepo='*' --enablerepo=vault-base,vault-updates,vault-extras,epel-archive install fail2ban ipset 2>&1 | tail -5
rpm -q fail2ban ipset

echo "=== конфигурация ==="
mkdir -p /etc/fail2ban/jail.d
cat > /etc/fail2ban/jail.d/dsh.local <<'EOF'
[DEFAULT]
banaction = firewallcmd-ipset
banaction_allports = firewallcmd-ipset
backend = auto
bantime = 3600
findtime = 600
maxretry = 5
ignoreip = 127.0.0.1/8 ::1 62.213.48.144

[sshd]
enabled = true
port = ssh
maxretry = 5
bantime = 3600

[nginx-limit-req]
enabled = true
filter = nginx-limit-req
logpath = /var/log/nginx/*error.log
maxretry = 20
findtime = 60
bantime = 1800
action = firewallcmd-ipset[name=nginx-limit-req, port="http,https"]

[nginx-botsearch]
enabled = true
filter = nginx-botsearch
logpath = /var/log/nginx/*access*.log
maxretry = 5
findtime = 300
bantime = 3600
action = firewallcmd-ipset[name=nginx-botsearch, port="http,https"]

[nginx-http-auth]
enabled = true
filter = nginx-http-auth
logpath = /var/log/nginx/*error.log
maxretry = 5
bantime = 3600
EOF

fail2ban-client -t 2>&1 | tail -3 || { echo "CONFIG FAIL"; exit 1; }

echo "=== запуск ==="
systemctl enable --now fail2ban 2>&1 | tail -2
sleep 3
systemctl is-active fail2ban
fail2ban-client status 2>&1

echo "=== тест бана/разбана (192.0.2.55) ==="
fail2ban-client set nginx-botsearch banip 192.0.2.55 2>&1 | tail -1
sleep 1
ipset list 2>/dev/null | grep -A5 "f2b-nginx-botsearch" | head -8 || true
firewall-cmd --direct --get-all-rules 2>/dev/null | grep -i fail2ban | head -3 || true
fail2ban-client set nginx-botsearch unbanip 192.0.2.55 2>&1 | tail -1

echo "=== статус джейлов ==="
for j in sshd nginx-limit-req nginx-botsearch nginx-http-auth; do echo "--- $j"; fail2ban-client status "$j" 2>&1 | sed 's/^/  /'; done
