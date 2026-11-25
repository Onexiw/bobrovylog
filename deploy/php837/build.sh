#!/bin/bash
set -u
LOG=/root/php837-build.log
exec > >(tee -a "$LOG") 2>&1
echo "=== $(date) сборка PHP 8.3.37 ==="
D=/usr/local/src
cd "$D"

echo "=== проверка версии на php.net ==="
curl -sS "https://www.php.net/releases/index.php?json&version=8.3" 2>/dev/null | head -c 300; echo

if [ ! -f php-8.3.37.tar.gz ]; then
  curl -fsSLO https://www.php.net/distributions/php-8.3.37.tar.gz || { echo "ОШИБКА загрузки"; exit 1; }
fi
sha256sum php-8.3.37.tar.gz
rm -rf php-8.3.37
tar xzf php-8.3.37.tar.gz
cd php-8.3.37

./configure \
  --prefix=/opt/php-8.3.37 \
  --with-config-file-path=/opt/php-8.3.37/etc \
  --with-config-file-scan-dir=/opt/php-8.3.37/etc/php.d \
  --enable-fpm --with-fpm-user=bitrix --with-fpm-group=bitrix \
  --disable-cgi --disable-phpdbg \
  --with-openssl=/usr/local/src/openssl-1.1.1w --with-openssl-opt=enable-tls1_3 \
  --with-zlib \
  --enable-opcache --enable-sockets --enable-pcntl \
  --without-sqlite3 --without-pdo-sqlite \
  --without-pear \
  2>&1 | tail -6
[ -f Makefile ] || { echo "CONFIGURE_FAIL"; exit 1; }
make -j2 2>&1 | tail -6
[ -x sapi/fpm/php-fpm ] || { echo "BUILD_FAIL"; exit 1; }
make install 2>&1 | tail -3
/opt/php-8.3.37/bin/php -v | head -1
/opt/php-8.3.37/sbin/php-fpm -v | head -1
echo "=== $(date) готово ==="
