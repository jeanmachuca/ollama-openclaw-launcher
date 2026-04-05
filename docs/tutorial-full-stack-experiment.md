# Full-stack experiment: OpenClaw, Ollama, Meta `llama-model`, and `training-stack`

This tutorial walks through **one coherent lab** that uses all major moving parts in this repository:

| Piece | What you do here |
|-------|------------------|
| **ollama-stack** | Pull a small chat model, verify the HTTP API from the host. |
| **llama-stack** | List available Meta CLI models (`./llama-model.sh`); optional `download` if you have Meta license / signed URL. |
| **training-stack** | Persist experiment notes under `/training`, read shared **`/models`**, and run a **Python probe** that talks to Ollama on the Docker network. |
| **openclaw** | Reach the gateway on the host, point OpenClaw at **Ollama** (same weights as above). |

**Time:** first run (image builds + model pull) often **30–90+ minutes** depending on bandwidth and CPU; later iterations are faster.

**Companion files**

- Example script: [`src/training-stack/examples/training-experiment/probe_stack.py`](../src/training-stack/examples/training-experiment/probe_stack.py) (run from **`training-stack`** with the repo mounted read-only at **`/repo`** — see Part 5.2).
- Shorter references: [quick-start.md](quick-start.md), [tutorial.md](tutorial.md), [examples-llama3.2-1b-instruct.md](examples-llama3.2-1b-instruct.md), [README.md](README.md).

---

## How the pieces connect

```mermaid
flowchart LR
  subgraph volumes["Docker volumes"]
    MD["model_data\n/models"]
    TD["training_data\n/training"]
    OH["openclaw_home\n/home/openclaw"]
  end
  O[ollama-stack] --> MD
  L[llama-stack] --> MD
  T[training-stack] --> TD
  T -.->|read-only| MD
  OC[openclaw] --> OH
  OC -->|OLLAMA_HOST| O
```

- **Ollama pulls** and **`.gguf`** files you copy into **`model_data`** all appear under **`/models`** inside **ollama-stack**, **llama-stack**, and **training-stack** (training: **read-only**).
- **OpenClaw** does **not** mount **`model_data`**; it calls **Ollama** at **`http://ollama-stack:11434`** by default (`docker-compose.yml` / `.env`).
- **training-stack** writes datasets, logs, and checkpoints under **`/training`** only.

---

## Prerequisites

- **Docker** and **Docker Compose v2**.
- This repository cloned; all commands from the **repository root** (where `docker-compose.yml` lives).
- **Disk and RAM** suitable for at least one small model (e.g. **Llama 3.2 1B**–class via Ollama is a good starting point).

```bash
cp .env.example .env
# Optional: set OLLAMA_PORT, OPENCLAW_GATEWAY_PORT, OLLAMA_HOST, etc.
```

---

## Part 1 — Build toolbox images (recommended once)

```bash
docker compose --profile tools build
```

This builds **ollama-stack**, **llama-stack**, **training-stack**, and the **openclaw** image. The first build can take a long time.

---

## Part 2 — Start the full stack (OpenClaw + dependencies)

The **openclaw** service **`depends_on`** **ollama-stack**, **llama-stack**, and **training-stack**, so a single “up” brings everything on the same network.

```bash
./restart.sh
# or wait until healthy:
./start.sh
```

Check containers:

```bash
docker compose --profile openclaw ps
```

**OpenClaw gateway (host):** by default **`http://127.0.0.1:18789`** (override with **`OPENCLAW_GATEWAY_PORT`** in `.env`).

**Ollama (host):** **`http://127.0.0.1:${OLLAMA_PORT:-11434}`**.

First-time **openclaw** setup runs inside the container on startup (see `src/openclaw-stack/docker-entrypoint.sh`). When the gateway is up, you can run onboarding if you use the project scripts:

```bash
./setup.sh
```

Use **`./doctor.sh`** if something looks wrong. See script comments in **`setup.sh`** about not racing first-time gateway setup.

---

## Part 3 — Ollama: pull a model and verify the API

### 3.1 Pull a small model

Either use the long-running **ollama-stack** from Part 2, or start Ollama alone with **`./start-ollama.sh`** if you are not running the full stack.

**Interactive (recommended for first try):**

```bash
./shell-ollama.sh
```

Inside the container (user **`ollama`**):

```bash
ollama pull llama3.2:1b
ollama run llama3.2:1b "Reply with one word: OK."
```

Exit the chat with **`/bye`** or Ctrl+D, then **`exit`**.

### 3.2 One-shot pull (no interactive shell)

```bash
docker compose --profile tools run --rm ollama-stack ollama pull llama3.2:1b
```

### 3.3 HTTP API from the host

```bash
curl -s "http://127.0.0.1:${OLLAMA_PORT:-11434}/api/tags"
curl -s "http://127.0.0.1:${OLLAMA_PORT:-11434}/api/generate" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "llama3.2:1b",
    "prompt": "Say hello in five words or fewer.",
    "stream": false
  }'
```

More tag variants and notes: [examples-llama3.2-1b-instruct.md](examples-llama3.2-1b-instruct.md).

---

## Part 4 — Meta `llama-model` CLI (`llama-stack`)

This path uses **Meta’s** CLI and catalog IDs — **not** the same strings as **`ollama pull`** (see the examples doc for the distinction).

### 4.1 List models

```bash
./llama-model.sh
# same as:
./llama-model.sh list
```

Or open a shell:

```bash
./shell-llama.sh
# then: llama-model list
```

### 4.2 Download (optional)

Downloading **from Meta** typically requires **license acceptance**, a **signed URL**, and interactive prompts. Use **`-it`** (the **`./llama-model.sh`** wrapper adds it when the first argument is **`download`**):

```bash
./llama-model.sh download --source meta --model-id "<MODEL_ID_FROM_META_DOCS>"
```

Artifacts often land under **`/models`** on **`model_data`** but may **not** be GGUF; conversion or a separate **`.gguf`** may be needed for llama.cpp–style tools. Details: [README.md](README.md) (GGUF section).

---

## Part 5 — `training-stack`: layout, probe script, persisted output

Use **`training-stack`** for anything that must **not** corrupt the shared model store: JSONL datasets, logs, your own checkpoints, small experiments.

### 5.1 Interactive shell

```bash
docker compose --profile tools run --rm -it training-stack bash
```

Inside (working directory **`/training`**):

```bash
mkdir -p runs/notebooks data/raw
ls -la
```

Everything under **`/training`** persists in volume **`training_data`**.

### 5.2 Run the repository probe (Ollama + `/models` from training)

The script **lists files** in **`/models`**, **GETs** **`http://ollama-stack:11434/api/tags`**, and writes **`/training/runs/probe-stack-output.json`**.

Mount the clone at **`/repo`** so the path mirrors the repo (**`/repo/src/training-stack/...`**) without using **`/src`** as the mount point (which would produce a confusing **`/src/src/...`** path).

From the **repository root**:

```bash
docker compose --profile tools run --rm \
  -v "$PWD:/repo:ro" \
  training-stack \
  python /repo/src/training-stack/examples/training-experiment/probe_stack.py
```

Inspect the JSON on the host by copying out of the volume, or read it from another **`training-stack`** session:

```bash
docker compose --profile tools run --rm -it training-stack bash -c 'cat /training/runs/probe-stack-output.json'
```

You should see **Ollama tags** matching the model you pulled (e.g. **`llama3.2:1b`**) and a **sample** of filenames under **`/models`** (Ollama blobs + any **`.gguf`** you copied there).

**Override Ollama URL** (only if you changed the service name or port inside Compose):

```bash
docker compose --profile tools run --rm \
  -e OLLAMA_INTERNAL_URL=http://ollama-stack:11434 \
  -v "$PWD:/repo:ro" \
  training-stack \
  python /repo/src/training-stack/examples/training-experiment/probe_stack.py
```

### 5.3 Install extra Python packages (optional)

The image is minimal. For one session:

```bash
docker compose --profile tools run --rm -it training-stack bash -c \
  'pip install --no-cache-dir transformers && python -c "import transformers; print(transformers.__version__)"'
```

For repeated use, extend **`src/training-stack/Dockerfile`** or add a **`requirements.txt`** and rebuild.

### 5.4 Promoting a file from `/training` to `/models` (optional)

**training-stack** cannot write to **`/models`**. If you export a **`.gguf`** (or other artifact) under **`/training`**, copy it into **`model_data`** with a one-off container (replace **`<project>`** with your Compose project name — see `docker compose config | grep '^name:'` or `docker volume ls`):

```bash
docker run --rm \
  -v "<project>_training_data:/from:ro" \
  -v "<project>_model_data:/models" \
  alpine:3.20 \
  cp /from/runs/my-export.gguf /models/my-export.gguf
```

---

## Part 6 — OpenClaw: use the same Ollama model

1. **ollama-stack** is running and the model is pulled (Part 3).
2. **openclaw** is running (Part 2).
3. In the OpenClaw UI / configuration, choose a provider that uses your **Ollama** instance. Inside Compose, **`OLLAMA_HOST`** defaults to **`http://ollama-stack:11434`** — OpenClaw does **not** store weights; pulls remain on **`model_data`** via **ollama-stack**.

4. Select the **same model name** you pulled (e.g. **`llama3.2:1b`**).

Extended notes: [examples-llama3.2-1b-instruct.md § OpenClaw](examples-llama3.2-1b-instruct.md#4-openclaw-uses-the-same-ollama-api), [README.md — OpenClaw and where models live](README.md#openclaw-and-where-models-live).

### Optional: repo-mounted agents

```bash
./add-agent.sh lab-assistant
./restart.sh
```

See [custom-agents/README.md](../custom-agents/README.md).

---

## Part 7 — Backup and teardown

**Backup volumes** before large experiments or upgrades:

```bash
./backup.sh
```

**Stop everything:**

```bash
./stop.sh --all
```

---

## Troubleshooting

| Symptom | What to check |
|--------|----------------|
| **`curl` to Ollama fails on host** | **`ollama-stack`** running; **`OLLAMA_PORT`** matches URL; firewall. |
| **Probe cannot reach `ollama-stack:11434`** | Run **`probe_stack.py`** only via **`docker compose … training-stack`** (same network as **ollama-stack**), not from the bare host. |
| **Empty or missing `/models` files in probe** | Normal until you **`ollama pull`** or copy a **`.gguf`** into **`model_data`**. |
| **OpenClaw cannot see models** | Confirm **`ollama pull`** completed; **`OLLAMA_HOST`** in **openclaw** points at **ollama-stack**; see [README.md](README.md). |
| **`llama-model download` errors** | Meta license / signed URL / CLI version; not the same as Ollama tags. |
| **Volume names** | Compose prefixes with project name — use **`docker volume ls`**. |

---

## See also

- [tutorial.md](tutorial.md) — shorter end-to-end overview  
- [quick-start.md](quick-start.md) — all helper scripts  
- [README.md](README.md) — volumes, GGUF hygiene, `stop.sh`  
- [src/training-stack/examples/training-experiment/probe_stack.py](../src/training-stack/examples/training-experiment/probe_stack.py)
