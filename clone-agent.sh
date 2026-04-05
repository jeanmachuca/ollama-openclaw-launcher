#!/usr/bin/env sh
# Clone an agent repo into custom-agents/<name>/ (mounted as ~/.openclaw/agents/<name>).
set -eu
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

usage() {
  echo "Usage: $0 <agent-name> <git-url>"
  echo "  Clones into custom-agents/<agent-name>/ (must not exist yet)."
  exit "${1:-1}"
}

[ "$#" -eq 2 ] || usage
name="$1"
url="$2"
case "$name" in
  '' | *[!a-zA-Z0-9_-]*)
    echo "Invalid agent name: use letters, digits, underscore, hyphen only." >&2
    exit 1
    ;;
esac

target="custom-agents/$name"
if [ -e "$target" ]; then
  echo "Path already exists: $target" >&2
  exit 1
fi

git clone "$url" "$target"
echo "Cloned into $target — visible in-container as ~/.openclaw/agents/$name"
