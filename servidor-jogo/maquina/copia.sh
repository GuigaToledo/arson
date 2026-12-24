#!/usr/bin/env bash
# Cópia de segurança do que só existe no servidor (leilão, chaves de GM, banidos, registros). Guarda 14 dias.
set -euo pipefail
D=/var/backups/arson
install -d -m 700 "$D"
A="$D/arson-$(TZ=America/Sao_Paulo date +%F_%H%M).tar.gz"
umask 077
tar -czf "$A.tmp" -C / --exclude='*/pacotes' --exclude='*/logs' --exclude='*/ordens' --exclude='*/respostas' var/lib/arson/dados etc/arson
mv "$A.tmp" "$A"
find "$D" -name 'arson-*.tar.gz' -mtime +14 -delete
echo "$A"
