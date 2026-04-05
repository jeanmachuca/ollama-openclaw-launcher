#!/usr/bin/env sh
# Stop Docker Compose services for this repo: full project (--all) or named services only.
set -eu
cd "$(dirname "$0")"

usage() {
  printf '%s\n' \
    "Usage: $0 --all | all | -a" \
    "       $0 <service> [<service>...]" \
    "" \
    "  --all, -a, all   Tear down the whole project (docker compose down --remove-orphans)." \
    "  <service>        Stop only the listed services (docker compose stop)." \
    "" \
    "Services: ollama-stack, llama-stack, training-stack, openclaw, tailscale" \
    ""
  exit "${1:-0}"
}

case "${1:-}" in
  -h | --help) usage 0 ;;
  "") usage 1 ;;
esac

case "$1" in
  --all | -a | all)
    docker compose down --remove-orphans
    ;;
  *)
    for s in "$@"; do
      case "$s" in
        ollama-stack | llama-stack | training-stack | openclaw | tailscale) ;;
        -h | --help | --all | -a | all)
          echo "stop.sh: place $s after a service name or use: $0 --all" >&2
          exit 1
          ;;
        *)
          echo "stop.sh: unknown service: $s" >&2
          echo "Expected: ollama-stack, llama-stack, training-stack, openclaw, tailscale" >&2
          exit 1
          ;;
      esac
    done
    docker compose stop "$@"
    ;;
esac
