#!/bin/sh
set -e
# Named volumes mount as root; fix ownership then run Ollama as the ollama user (never as root).
if [ "$(id -u)" = "0" ]; then
  chown -R ollama:ollama /home/ollama/.ollama /workspace /models
  exec gosu ollama "$@"
fi
exec "$@"
