#!/usr/bin/env bash
# Roda a cada minuto (arson-atualiza.timer).
# 1) Saiu versão nova do jogo? Baixa o MESMO pacote dos jogadores, confere tamanho e assinatura (sha256),
#    avisa quem está jogando, troca e reinicia.
# 2) O jogo travou (parou de dar sinal)? Reinicia. 3) Ligado há mais de um dia e vazio? Reinicia para renovar a memória.
set -uo pipefail
BASE="${ARSON_BASE:-https://github.com/GuigaToledo/arson/releases/download/pc}"
AQUI=/opt/arson
ESTADO=/var/lib/arson/dados/godot/app_userdata/Arson/servidor/estado.json
diz() { echo "$*"; }

trocar() {
  local inf jogo sha tam
  inf="$(curl -fsSL --proto '=https' --max-time 20 "$BASE/versao.json?t=$(date +%s)")" || { diz "sem resposta do GitHub; tento de novo no próximo minuto"; return 0; }
  jogo="$(jq -r '.jogo // ""' <<<"$inf")"; sha="$(jq -r '.sha256 // ""' <<<"$inf")"; tam="$(jq -r '.tam // 0' <<<"$inf")"
  [[ "$sha" =~ ^[0-9a-f]{64}$ && "$jogo" =~ ^[0-9a-f]{7,40}$ && "$tam" =~ ^[0-9]+$ ]] || { diz "versao.json estranho; ignoro"; return 0; }
  [ "$tam" -gt 10000000 ] && [ "$tam" -lt 1500000000 ] || { diz "tamanho estranho ($tam); ignoro"; return 0; }
  [ "$sha" = "$(cat "$AQUI/jogo.sha" 2>/dev/null)" ] && return 0
  diz "versão nova: $jogo ($((tam / 1048576)) MB)"
  rm -f "$AQUI/novo.pck"
  curl -fsSL --proto '=https' --max-time 420 --max-filesize "$tam" -o "$AQUI/novo.pck" "$BASE/jogo.pck?t=$sha" || { diz "o download falhou"; rm -f "$AQUI/novo.pck"; return 0; }
  if [ "$(stat -c %s "$AQUI/novo.pck")" != "$tam" ] || [ "$(sha256sum "$AQUI/novo.pck" | cut -d' ' -f1)" != "$sha" ]; then
    diz "o pacote baixado não confere com a assinatura; jogo fora"; rm -f "$AQUI/novo.pck"; return 0
  fi
  if systemctl is-active -q arson; then
    /usr/local/bin/arson avisar-reinicio 15 "Atualização do jogo" >/dev/null 2>&1 && sleep 15
  fi
  chmod 644 "$AQUI/novo.pck"
  [ -f "$AQUI/jogo.pck" ] && cp -f --reflink=auto "$AQUI/jogo.pck" "$AQUI/anterior.pck"
  mv -f "$AQUI/novo.pck" "$AQUI/jogo.pck"
  echo "$sha" > "$AQUI/jogo.sha"; echo "$jogo" > "$AQUI/jogo.versao"
  systemctl is-enabled -q arson && systemctl restart arson
  diz "trocado para $jogo"
  exit 0
}

vigiar() {
  systemctl is-active -q arson || return 0
  local ligado agora sinal gente
  agora=$(date +%s)
  ligado=$(( agora - $(date -d "$(systemctl show arson -p ActiveEnterTimestamp --value)" +%s) ))
  [ "$ligado" -lt 180 ] && return 0
  sinal=$(stat -c %Y "$ESTADO" 2>/dev/null || echo 0)
  if [ "$sinal" -gt 0 ] && [ $((agora - sinal)) -gt 90 ]; then
    diz "o jogo não dá sinal há $((agora - sinal)) s: reinicio"; systemctl restart arson; return 0
  fi
  gente="$(jq -r '.jogadores | length' "$ESTADO" 2>/dev/null || echo 1)"
  if [ "$ligado" -gt 86400 ] && [ "$gente" = 0 ]; then
    diz "ligado há mais de um dia e vazio: reinicio para renovar a memória"; systemctl restart arson
  fi
}

trocar
vigiar
