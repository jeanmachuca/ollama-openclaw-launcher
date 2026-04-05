# Training experiment example

Ships with **`training-stack`** (see `src/training-stack/Dockerfile`).

- **`probe_stack.py`** — run inside **`training-stack`** to list **`/models`**, call the Ollama HTTP API at **`http://ollama-stack:11434`**, and write **`/training/runs/probe-stack-output.json`**.

Mount the repo at **`/repo`** (e.g. **`-v "$PWD:/repo:ro"`**) and run **`python /repo/src/training-stack/examples/training-experiment/probe_stack.py`** so the path matches your tree.

See **[docs/tutorial-full-stack-experiment.md](../../../../docs/tutorial-full-stack-experiment.md)** for the full walkthrough (OpenClaw, Ollama, `llama-model`, and this probe).
