# ollama-openclaw-launcher

Docker Compose stacks for **Ollama**, **OpenClaw**, **Meta llama-model CLI**, and a **Python training** toolbox with shared model storage.

- **Quick start (all scripts):** [docs/quick-start.md](docs/quick-start.md)
- **Helper scripts:** `llama-model.sh`, `shell-llama.sh` (Meta **`llama-model`** in **llama-stack**); `add-agent.sh`, `clone-agent.sh` (repo **`custom-agents/`** → OpenClaw **`~/.openclaw/agents`**). Details in [quick-start](docs/quick-start.md).
- **Documentation:** [docs/README.md](docs/README.md) (volumes, GGUF, backups)
- **Tutorial:** [docs/tutorial.md](docs/tutorial.md) (experiment with models and training flows)
- **Full-stack lab:** [docs/tutorial-full-stack-experiment.md](docs/tutorial-full-stack-experiment.md) (OpenClaw + Ollama + `llama-model` + `training-stack`, includes [`src/training-stack/examples/training-experiment/probe_stack.py`](src/training-stack/examples/training-experiment/probe_stack.py))
- **Examples:** [docs/examples-llama3.2-1b-instruct.md](docs/examples-llama3.2-1b-instruct.md) (Llama 3.2 1B Instruct via Ollama tags, API, OpenClaw)
- **Stop stack:** `./stop.sh --all` (full down) or `./stop.sh <service> …` — see [docs/README.md](docs/README.md#stopping-services-stopsh)
