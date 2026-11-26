#!/usr/bin/env bash
# Corre la app web contra dev (optinova-db). Uso: ./scripts/run-dev.sh [puerto]
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ ! -f env/dev.json ]]; then
  echo "Falta env/dev.json: copia env/dev.example.json y pon la publishable key de dev." >&2
  exit 1
fi

fvm flutter run -d web-server --web-port="${1:-8080}" \
  --no-web-resources-cdn \
  --dart-define-from-file=env/dev.json
