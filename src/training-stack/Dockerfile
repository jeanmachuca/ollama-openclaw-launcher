# syntax=docker/dockerfile:1
# Toolbox for fine-tuning, dataset prep, and training scripts. Persistent data: /training (training_data volume).
# Base models/checkpoints are available read-only at /models (shared model_data volume).
#
# Examples (from repo root):
#   docker compose --profile tools build training-stack
#   docker compose --profile tools run --rm -it training-stack bash
#   docker compose --profile tools run --rm -v "$PWD:/repo:ro" training-stack \
#     python /repo/src/training-stack/examples/training-experiment/probe_stack.py

FROM python:3.12-slim-bookworm

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    git \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /training
VOLUME ["/training"]

ENTRYPOINT []
CMD ["python", "--version"]
