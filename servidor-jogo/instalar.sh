#!/usr/bin/env bash
# Instala (ou atualiza) o servidor do Arson numa máquina Ubuntu 24.04 (ARM ou x86), já com as proteções.
# Pode rodar quantas vezes quiser. Uso, na máquina, de dentro da pasta servidor-jogo:
#   sudo ./instalar.sh --principal    o mundo de todos       sudo ./instalar.sh --sala=nome    uma sala de testes
# Sem nada, mantém o mundo em que já estava.
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "rode com sudo"; exit 1; }
cd "$(dirname "$0")"
VER="4.4.1"      # a mesma do instalador dos jogadores (.github/workflows/windows.yml)
SALA="${1:-}"
case "$(uname -m)" in
  aarch64|arm64) ARCH=arm64; LIB_SHA=bdc8c9d0fae4bb91b08ebf1ccb37aa8fb0ed738e41aa5baa2ccdae12d36a0531 ;;
  x86_64) ARCH=x86_64; LIB_SHA=88c927c551592f526fdb13fab28536629fae026f8d738d7d83ce2cf2493db9e3 ;;
  *) echo "processador não suportado: $(uname -m)"; exit 1 ;;
esac

echo "== programas"
export DEBIAN_FRONTEND=noninteractive
apt-get update -q >/dev/null
apt-get install -y -q curl unzip jq openssl fontconfig fail2ban python3-systemd unattended-upgrades iptables-persistent bsdextrautils >/dev/null

echo "== usuário sem senha e sem acesso, só para o jogo"
id arson >/dev/null 2>&1 || useradd --system --home-dir /var/lib/arson --shell /usr/sbin/nologin arson

echo "== Godot oficial $VER ($ARCH) e a rede WebRTC"
install -d -m 755 /opt/arson /etc/arson; install -d -o arson -g arson -m 750 /var/lib/arson
if [ "$(cat /opt/arson/godot.versao 2>/dev/null)" != "$VER-$ARCH" ]; then
  T="$(mktemp -d)"
  P="Godot_v${VER}-stable_export_templates.tpz"
  curl -fsSL -o "$T/$P" "https://github.com/godotengine/godot/releases/download/${VER}-stable/$P"
  curl -fsSL -o "$T/soma" "https://github.com/godotengine/godot/releases/download/${VER}-stable/SHA512-SUMS.txt"
  (cd "$T" && grep " $P\$" soma | sha512sum -c --quiet -) || { echo "o Godot baixado não confere"; exit 1; }
  unzip -q -j "$T/$P" "templates/linux_release.$ARCH" -d "$T"
  install -m 755 "$T/linux_release.$ARCH" /opt/arson/arson-jogo
  echo "$VER-$ARCH" > /opt/arson/godot.versao
  rm -rf -- "${T:?}"
fi
L="libwebrtc_native.linux.template_release.$ARCH.so"
if ! echo "$LIB_SHA  /opt/arson/$L" | sha256sum -c --quiet - 2>/dev/null; then
  curl -fsSL -o /opt/arson/lib.nova "https://raw.githubusercontent.com/GuigaToledo/arson/main/godot/addons/webrtc_native/lib/$L"
  echo "$LIB_SHA  /opt/arson/lib.nova" | sha256sum -c --quiet - || { echo "a biblioteca de rede não confere"; exit 1; }
  chmod 644 /opt/arson/lib.nova; mv -f /opt/arson/lib.nova "/opt/arson/$L"
fi

echo "== serviço, atualização automática, cópias e o comando arson"
install -m 755 maquina/atualizar.sh maquina/copia.sh /opt/arson/
install -m 755 maquina/arson /usr/local/bin/arson
install -m 644 maquina/*.service maquina/*.timer /etc/systemd/system/
case "$SALA" in
  --sala=*) echo "ARSON_ARGS=$SALA" > /etc/arson/arson.env ;;
  --principal) echo "ARSON_ARGS=" > /etc/arson/arson.env ;;
  *) [ -f /etc/arson/arson.env ] || echo "ARSON_ARGS=" > /etc/arson/arson.env ;;
esac
# a senha deste servidor no servidor de salas: nasce aqui e só é copiada para o cofre dele (veja LEIAME.md)
[ -s /etc/arson/sinal.token ] || (umask 077; openssl rand -hex 32 > /etc/arson/sinal.token)
chmod 700 /etc/arson; chmod 600 /etc/arson/sinal.token

echo "== proteção"
# entrada só com chave, sem root, poucas tentativas
cat > /etc/ssh/sshd_config.d/10-arson.conf <<'C'
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
PubkeyAuthentication yes
AuthenticationMethods publickey
MaxAuthTries 3
MaxStartups 5:50:20
LoginGraceTime 20
AllowUsers ubuntu
X11Forwarding no
AllowAgentForwarding no
AllowTcpForwarding no
PermitTunnel no
PermitUserEnvironment no
ClientAliveInterval 120
ClientAliveCountMax 3
C
sshd -t && systemctl reload ssh
# quem insiste em adivinhar a entrada fica barrado, cada vez por mais tempo
cat > /etc/fail2ban/jail.d/arson.local <<'C'
[DEFAULT]
backend = systemd
bantime = 1h
bantime.increment = true
bantime.factor = 4
bantime.maxtime = 4w
findtime = 30m
maxretry = 4
[sshd]
enabled = true
mode = aggressive
C
systemctl enable -q fail2ban; systemctl restart fail2ban
# correções de segurança do sistema sozinhas; se precisar religar a máquina, às 5h15
cat > /etc/apt/apt.conf.d/52arson <<'C'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
APT::Periodic::AutocleanInterval "7";
Unattended-Upgrade::Automatic-Reboot "true";
Unattended-Upgrade::Automatic-Reboot-Time "05:15";
Unattended-Upgrade::Remove-Unused-Dependencies "true";
C
systemctl enable -q --now unattended-upgrades
timedatectl set-timezone America/Sao_Paulo
# rede: o jogo só usa UDP 40000-44999 (a mesma faixa aberta na nuvem) e o sistema recusa pacotes forjados
cat > /etc/sysctl.d/90-arson.conf <<'C'
net.ipv4.ip_local_port_range = 40000 44999
net.core.rmem_max = 4194304
net.core.wmem_max = 4194304
net.ipv4.tcp_syncookies = 1
net.ipv4.conf.all.rp_filter = 1
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.all.send_redirects = 0
net.ipv4.conf.all.accept_source_route = 0
net.ipv6.conf.all.accept_redirects = 0
kernel.dmesg_restrict = 1
kernel.kptr_restrict = 2
kernel.unprivileged_bpf_disabled = 1
kernel.yama.ptrace_scope = 2
fs.protected_fifos = 2
fs.protected_regular = 2
C
sysctl -q --system >/dev/null 2>&1 || true
limpa() { while iptables -C INPUT "$@" 2>/dev/null; do iptables -D INPUT "$@"; done; }
JOGO=(-p udp --dport 40000:44999 -j ACCEPT)
INUNDA=(-p udp --dport 40000:44999 -m hashlimit --hashlimit-name arson_udp --hashlimit-mode srcip --hashlimit-above 1500/sec --hashlimit-burst 3000 -j DROP)
SSHN=(-p tcp --dport 22 -m conntrack --ctstate NEW -m hashlimit --hashlimit-name arson_ssh --hashlimit-mode srcip --hashlimit-above 20/min --hashlimit-burst 20 -j DROP)
limpa "${JOGO[@]}"; limpa "${INUNDA[@]}"; limpa "${SSHN[@]}"
# na ordem: excesso é descartado antes da regra que aceita conversas já abertas; o jogo entra antes do "recusa tudo"
iptables -I INPUT 1 "${INUNDA[@]}"
iptables -I INPUT 2 "${SSHN[@]}"
N="$(iptables -L INPUT --line-numbers -n | awk '/REJECT|DROP/ && $1>2 {print $1; exit}')"
iptables -I INPUT "${N:-3}" "${JOGO[@]}"
netfilter-persistent save >/dev/null 2>&1
# programas que a máquina não precisa ter ligados
for s in rpcbind.socket rpcbind.service ModemManager.service; do systemctl disable -q --now "$s" 2>/dev/null || true; done   # iscsid fica: o disco da Oracle usa

echo "== primeiro pacote do jogo"
systemctl daemon-reload
systemctl enable -q --now arson-atualiza.timer arson-copia.timer
[ -f /opt/arson/jogo.pck ] || systemctl start arson-atualiza
systemctl enable -q arson; systemctl restart arson
sleep 8; arson status
echo; echo "Pronto. Digite: arson"
