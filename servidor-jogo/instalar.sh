#!/usr/bin/env bash
# Instala o servidor do Arson numa máquina Linux (Oracle Cloud, Ubuntu ou Oracle Linux; ARM ou x86).
# Uso, na máquina:  curl -fsSL https://raw.githubusercontent.com/GuigaToledo/arson/main/servidor-jogo/instalar.sh | sudo bash
set -euo pipefail
GODOT_VER="4.4.1-stable"
REPO="https://github.com/GuigaToledo/arson.git"

[ "$(id -u)" = 0 ] || { echo "rode com sudo"; exit 1; }
case "$(uname -m)" in
  aarch64|arm64) ARCH=arm64 ;;
  x86_64) ARCH=x86_64 ;;
  *) echo "processador não suportado: $(uname -m)"; exit 1 ;;
esac
echo "== processador: $ARCH"

echo "== pacotes"
if command -v apt-get >/dev/null; then
  apt-get update -q && DEBIAN_FRONTEND=noninteractive apt-get install -y -q git unzip curl fontconfig
else
  dnf install -y -q git unzip curl fontconfig
fi

echo "== memória extra em disco (swap de 2 GB: a máquina grátis x86 só tem 1 GB)"
if [ ! -f /swapfile ] && [ "$(awk '/MemTotal/ {print $2}' /proc/meminfo)" -lt 3000000 ]; then
  (fallocate -l 2G /swapfile || dd if=/dev/zero of=/swapfile bs=1M count=2048) && chmod 600 /swapfile && mkswap /swapfile && swapon /swapfile
  grep -q /swapfile /etc/fstab || echo "/swapfile none swap sw 0 0" >> /etc/fstab
fi

echo "== usuário arson"
id arson >/dev/null 2>&1 || useradd -m -s /bin/bash arson

echo "== código do jogo"
if [ -d /home/arson/arson/.git ]; then
  sudo -u arson git -C /home/arson/arson pull --ff-only -q
else
  sudo -u arson git clone -q --depth 50 "$REPO" /home/arson/arson
fi

echo "== Godot $GODOT_VER ($ARCH)"
if [ ! -x /home/arson/godot/godot ]; then
  sudo -u arson mkdir -p /home/arson/godot
  cd /home/arson/godot
  Z="Godot_v${GODOT_VER}_linux.${ARCH}"
  sudo -u arson curl -fsSL -o g.zip "https://github.com/godotengine/godot/releases/download/${GODOT_VER}/${Z}.zip"
  # confere com o hash oficial do Godot antes de usar
  grep " ${Z}.zip$" /home/arson/arson/ferramentas/godot-sha512.txt | sed "s/ ${Z}.zip$/ g.zip/" | sha512sum -c - || { echo "o Godot baixado não confere"; rm -f g.zip; exit 1; }
  sudo -u arson unzip -q -o g.zip && rm -f g.zip
  mv "$Z" godot && chown arson:arson godot && chmod +x godot
fi

echo "== rede: libera UDP (o WebRTC dos jogadores chega por UDP)"
if command -v firewall-cmd >/dev/null && systemctl is-active -q firewalld; then
  firewall-cmd -q --permanent --add-port=1024-65535/udp && firewall-cmd -q --reload
elif command -v iptables >/dev/null; then
  iptables -C INPUT -p udp --dport 1024:65535 -j ACCEPT 2>/dev/null || iptables -I INPUT 1 -p udp --dport 1024:65535 -j ACCEPT
  if command -v netfilter-persistent >/dev/null; then netfilter-persistent save -q 2>/dev/null || netfilter-persistent save; fi
fi

echo "== primeira importação dos arquivos do jogo (demora alguns minutos)"
sudo -u arson /home/arson/godot/godot --headless --path /home/arson/arson/godot --import >/dev/null 2>&1 || true

echo "== serviço (liga junto com a máquina e religa se cair)"
cp /home/arson/arson/servidor-jogo/arson.service /etc/systemd/system/arson.service
chmod +x /home/arson/arson/servidor-jogo/rodar.sh
systemctl daemon-reload
systemctl enable --now arson
sleep 60
echo
journalctl -u arson --no-pager -n 15
echo
echo "Pronto. Para acompanhar: sudo journalctl -u arson -f"
