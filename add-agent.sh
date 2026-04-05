#!/usr/bin/env sh
# Create a new OpenClaw agent under custom-agents/ (mounted as ~/.openclaw/agents in the container).
set -eu
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

usage() {
  echo "Usage: $0 <agent-name>"
  echo "  Creates custom-agents/<agent-name>/SOUL.md with a minimal template."
  echo "  Name: letters, digits, underscore, hyphen only."
  exit "${1:-1}"
}

[ "$#" -eq 1 ] || usage
name="$1"
case "$name" in
  '' | *[!a-zA-Z0-9_-]*)
    echo "Invalid agent name: use letters, digits, underscore, hyphen only." >&2
    exit 1
    ;;
esac

dir="custom-agents/$name"
mkdir -p "$dir"
if [ -f "$dir/SOUL.md" ]; then
  echo "Already exists: $dir/SOUL.md" >&2
  exit 1
fi

{
  echo "# Agent: $name"
  echo
  echo "## Identity"
  echo "Describe role, expertise, and tone."
  echo
  echo "## Communication"
  echo "Style, language, and response length."
  echo
  echo "## Rules"
  echo "Boundaries, priorities, and tools/skills to prefer."
} >"$dir/SOUL.md"

echo "Created $dir/SOUL.md"
echo "Restart or recreate the openclaw service if it is already running so it picks up new files."
