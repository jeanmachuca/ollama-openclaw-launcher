#!/usr/bin/env sh
# Start the Ollama API (docker compose). Models: model_data volume at /models; cwd: /workspace.
set -eu
cd "$(dirname "$0")"

case "${1:-}" in
  -h | --help)
    printf '%s\n' "Usage: $0 [-f|--foreground]" "" "  (default)  Build if needed and run ollama serve in the background." "  -f         Run in the foreground (logs to the terminal)." ""
    exit 0
    ;;
  -f | --foreground)
    exec docker compose --profile tools up --build ollama-stack
    ;;
  *)
    docker compose --profile tools up -d --build ollama-stack
    port="${OLLAMA_PORT:-11434}"
    printf 'Ollama listening on http://127.0.0.1:%s (set OLLAMA_PORT to change).\n' "$port"
    ;;
esac
