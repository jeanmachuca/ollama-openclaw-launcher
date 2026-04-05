#!/usr/bin/env sh
# Run Meta llama-model inside llama-stack (shared /models volume).
# From repo root: ./llama-model.sh [args...]
# With no args, runs: llama-model list
# Uses -it automatically when the first argument is "download" (TTY prompts).
set -eu
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

usage() {
  echo "Usage: $0 [llama-model args...]"
  echo "  With no arguments, runs: llama-model list"
  echo "  Examples:"
  echo "    $0 list"
  echo "    $0 download --source meta --model-id <MODEL_ID>"
  echo "  See: src/llama-stack/Dockerfile and docs/README.md (model_data / GGUF)."
  exit "${1:-1}"
}

case "${1:-}" in
  -h | --help | help) usage 0 ;;
esac

if [ "$#" -eq 0 ]; then
  set -- list
fi

case "$1" in
  download)
    exec docker compose --profile tools run --rm -it llama-stack llama-model "$@"
    ;;
  *)
    exec docker compose --profile tools run --rm llama-stack llama-model "$@"
    ;;
esac
