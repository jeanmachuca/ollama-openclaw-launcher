# Training experiment example

Ships with **`training-stack`** (see `src/training-stack/Dockerfile`).

- **`probe_stack.py`** — run inside **`training-stack`** to list **`/models`**, call the Ollama HTTP API at **`http://ollama-stack:11434`**, and write **`/training/runs/probe-stack-output.json`**.

See **[docs/tutorial-full-stack-experiment.md](../../../../docs/tutorial-full-stack-experiment.md)** for the full walkthrough (OpenClaw, Ollama, `llama-model`, and this probe).
