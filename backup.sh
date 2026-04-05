#!/usr/bin/env sh
# Archive Docker Compose named volumes into ./backups/<timestamp>/ (tar.gz per volume).
set -eu
cd "$(dirname "$0")"

if [ -f .env ]; then
  set -a
  # shellcheck disable=SC1091
  . ./.env
  set +a
fi

BACKUP_ROOT="${BACKUP_ROOT:-backups}"
TS=$(date +%Y%m%d_%H%M%S)
mkdir -p "$BACKUP_ROOT/$TS"
DEST=$(cd "$BACKUP_ROOT/$TS" && pwd)

PROJECT="${COMPOSE_PROJECT_NAME:-}"
if [ -z "$PROJECT" ]; then
  PROJECT=$(docker compose config 2>/dev/null | awk '/^name: / {print $2; exit}')
fi
if [ -z "$PROJECT" ]; then
  PROJECT=$(basename "$PWD" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9_-]//g')
fi

# Keys under volumes: in docker-compose.yml (Compose names them ${PROJECT}_${key}).
VOLUMES="ollama_workspace model_data llama_workspace training_data openclaw_home tailscale_state"

for key in $VOLUMES; do
  full="${PROJECT}_${key}"
  if ! docker volume inspect "$full" >/dev/null 2>&1; then
    printf 'Skipping (not created yet): %s\n' "$full" >&2
    continue
  fi
  printf 'Backing up %s -> %s/%s.tar.gz\n' "$full" "$DEST" "$key"
  docker run --rm \
    -v "$full:/data:ro" \
    -v "$DEST:/backup:rw" \
    alpine:3.20 \
    tar czf "/backup/${key}.tar.gz" -C /data .
done

printf 'Done: %s\n' "$DEST"
