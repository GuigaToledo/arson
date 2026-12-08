#!/usr/bin/env bash
# Servidor dedicado do Arson (Linux): roda o jogo sem tela como anfitrião fixo do mundo online.
# Quando o site publica versão nova (version.json muda), baixa o código, reimporta e reinicia.
# Uso: ./servidor-jogo/rodar.sh   (de dentro da pasta do repositório; GODOT=caminho do executável)
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-$HOME/godot/godot}"
SITE="https://guigatoledo.github.io/arson/version.json"
SALA="${SALA:-}"
ARGS=(--servidor)
[ -n "$SALA" ] && ARGS+=("--sala=$SALA")

versao() { curl -fsS --max-time 15 "$SITE?t=$(date +%s)" 2>/dev/null || echo "?"; }

while true; do
  git pull --ff-only -q || echo "aviso: git pull falhou, sigo com o código que já tenho"
  "$GODOT" --headless --path godot --import >/dev/null 2>&1
  atual="$(versao)"
  echo "$(date '+%F %T') iniciando o servidor (site: $atual)"
  "$GODOT" --headless --path godot -- "${ARGS[@]}" &
  PID=$!
  while kill -0 "$PID" 2>/dev/null; do
    sleep 120
    nova="$(versao)"
    if [ "$nova" != "?" ] && [ "$atual" != "?" ] && [ "$nova" != "$atual" ]; then
      echo "$(date '+%F %T') versão nova no site ($nova): reiniciando"
      kill "$PID"; wait "$PID" 2>/dev/null
    fi
  done
  echo "$(date '+%F %T') o servidor parou; recomeça em 5 s"
  sleep 5
done
