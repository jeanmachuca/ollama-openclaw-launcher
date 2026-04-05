#!/usr/bin/env sh
# Interactive shell in llama-stack (same image as ./llama-model.sh).
set -eu
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"
exec docker compose --profile tools run --rm -it llama-stack /bin/bash
