#!/usr/bin/env python3
"""
Run inside training-stack: inspect /models, call Ollama on the compose network, log to /training.

Usage (from repository root; repo mounted at /repo so paths mirror the clone):

  docker compose --profile tools run --rm \\
    -v "$PWD:/repo:ro" training-stack \\
    python /repo/src/training-stack/examples/training-experiment/probe_stack.py

Requires training-stack and ollama-stack on the same Docker network (default in this repo).
"""
from __future__ import annotations

import json
import os
import sys
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

MODELS = Path("/models")
TRAINING = Path("/training")
RUNS = TRAINING / "runs"
OUT = RUNS / "probe-stack-output.json"
OLLAMA = os.environ.get("OLLAMA_INTERNAL_URL", "http://ollama-stack:11434")


def _list_models_dir() -> tuple[list[str], str | None]:
    names: list[str] = []
    if not MODELS.is_dir():
        return [], f"not a directory: {MODELS}"
    try:
        for p in sorted(MODELS.iterdir(), key=lambda x: x.name):
            if p.is_file():
                names.append(p.name)
    except OSError as e:
        return [], str(e)
    return names, None


def _fetch_ollama_tags() -> tuple[object | None, str | None]:
    url = f"{OLLAMA.rstrip('/')}/api/tags"
    try:
        with urllib.request.urlopen(url, timeout=15) as r:
            return json.loads(r.read().decode()), None
    except (urllib.error.URLError, TimeoutError, json.JSONDecodeError, OSError) as e:
        return None, str(e)


def main() -> int:
    RUNS.mkdir(parents=True, exist_ok=True)

    files, list_err = _list_models_dir()
    tags, ollama_err = _fetch_ollama_tags()

    payload = {
        "timestamp_utc": datetime.now(timezone.utc).isoformat(),
        "ollama_url_used": OLLAMA,
        "models_dir_path": str(MODELS),
        "models_dir_list_error": list_err,
        "models_dir_sample_filenames": files[:80],
        "models_dir_file_count": len(files),
        "ollama_api_tags": tags,
        "ollama_error": ollama_err,
    }

    OUT.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(payload, indent=2))
    print(f"\nWrote {OUT}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
