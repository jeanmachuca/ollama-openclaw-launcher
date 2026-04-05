# Tutorial: experiment with models and training

This walkthrough uses the **Docker Compose profile `tools`** defined in this repository. You run **Ollama** for interactive experiments, share weights via one **`model_data`** volume, and use **`training-stack`** for datasets and training scripts. Deeper reference lives in [`README.md`](README.md).

**All helper scripts** (`start-ollama.sh`, `restart.sh`, `stop.sh`, `backup.sh`, etc.): [`quick-start.md`](quick-start.md).

**Focused examples** (Llama 3.2 1B Instruct family, **`llama3.2:1b`**, API, OpenClaw): [`examples-llama3.2-1b-instruct.md`](examples-llama3.2-1b-instruct.md).

**End-to-end lab** (all services + `training-stack` probe script): [`tutorial-full-stack-experiment.md`](tutorial-full-stack-experiment.md).

---

## Prerequisites

- **Docker** and **Docker Compose** v2 installed.
- **Git** clone of this repository (you are reading files inside it).
- Optional: **GPU** on the host if you plan to install CUDA-enabled frameworks inside `training-stack` (the Compose file does not configure GPU passthrough by default; add `deploy.resources.reservations.devices` or the legacy `runtime: nvidia` pattern if you need it).

From the repository root:

```bash
cp .env.example .env
# Edit .env if you need OLLAMA_PORT, MODEL_FILENAME, etc.
```

Build all toolbox images once (optional but saves time later):

```bash
docker compose --profile tools build
```

---

## 1. How the pieces fit together

| Goal | Service | Persistent data |
|------|---------|-----------------|
| Chat / API / `ollama pull` | **ollama-stack** | **`model_data`** at `/models` (shared) + **`ollama_workspace`** at `/workspace` |
| Meta **`llama-model`** CLI | **llama-stack** | Same **`model_data`** + **`llama_workspace`** |
| Datasets, logs, fine-tune outputs | **training-stack** | **`training_data`** at `/training`; read models from **`/models`** (read-only) |
| OpenClaw gateway | **openclaw** | **`openclaw_home`** at `/home/openclaw`; model **weights** still live in **`model_data`** on **ollama-stack** (see [README.md — OpenClaw and where models live](README.md#openclaw-and-where-models-live)) |

**Important:** Ollama stores its library under **`OLLAMA_MODELS=/models`**, so **pulled models and GGUF files live in the same Docker volume** (`model_data`). That lets you experiment with Ollama and copy **`.gguf`** files into the same place for other tools. **OpenClaw** uses **`OLLAMA_HOST=http://ollama-stack:11434`** by default and does **not** duplicate that volume—pulls go to **ollama-stack**.

---

## 2. Experiment with models (Ollama)

### 2.1 Start the API

From the repo root:

```bash
./start-ollama.sh
```

By default the API is at **`http://127.0.0.1:11434`**. To use another host port, set **`OLLAMA_PORT`** in `.env` and restart.

Foreground logs (no daemon):

```bash
./start-ollama.sh -f
```

### 2.2 Pull and run a model

Open an interactive shell **as the same stack** (optional), or use **`curl`** from the host.

**Shell inside the Ollama container** (repo provides `./shell-ollama.sh`, which is equivalent to `docker compose ... run ollama-stack /bin/bash`):

```bash
./shell-ollama.sh
```

Inside the container (user **`ollama`**, **`/workspace`** is the working directory):

```bash
ollama pull llama3.2:1b
ollama run llama3.2:1b "Say hello in one sentence."
```

Type **`/bye`** or Ctrl+D to leave the chat, then **`exit`** to leave the container.

**From the host** (Ollama HTTP API), with the server running:

```bash
curl -s http://127.0.0.1:11434/api/tags | head
curl -s http://127.0.0.1:11434/api/generate -d '{
  "model": "llama3.2:1b",
  "prompt": "Why is the sky blue?",
  "stream": false
}'
```

Models you pull are stored under the **`model_data`** volume (inside the container: **`/models`**). They survive container restarts.

### 2.3 Stop the API

```bash
docker compose --profile tools stop ollama-stack
```

---

## 3. Add a GGUF file to the shared volume

Ollama can use pulled models; other workflows need a **`.gguf`** on disk. Put it into **`model_data`** so every service sees it under **`/models`**.

1. Download a **`.gguf`** from a trusted source (see [`README.md`](README.md) — Hugging Face, provenance, checksums).
2. Copy it into the volume. Replace **`<project>`** with your Compose project name (from `docker compose config | grep '^name:'` or `docker volume ls`):

   ```bash
   docker run --rm \
     -v "<project>_model_data:/models" \
     -v "$PWD:/host:ro" \
     alpine:3.20 \
     cp /host/your-model.gguf /models/model.gguf
   ```

3. If you use **`training-stack`**, open **`/models/model.gguf`** read-only from **`/training`** scripts.

4. **Ollama** does not automatically “register” arbitrary filenames as tag names the way **`ollama pull`** does. For pure GGUF experimentation, prefer **`training-stack`** or a **Modelfile** / import flow from [Ollama’s docs](https://github.com/ollama/ollama/blob/main/docs/modelfile.md); this repo does not wrap that for you.

---

## 4. Optional: Meta `llama-model` CLI (`llama-stack`)

Use this when you want Meta’s official download flow (license and signed URL as required):

```bash
docker compose --profile tools run --rm llama-stack llama-model list
docker compose --profile tools run --rm -it llama-stack \
  llama-model download --source meta --model-id <MODEL_ID>
```

Downloads land under **`/models`** on **`model_data`**. Native checkpoints are often **not** GGUF; convert or add a **`.gguf`** separately if your tooling needs it (see [`README.md`](README.md)).

---

## 5. Training and experimentation (`training-stack`)

Use **`training-stack`** for anything that should **not** overwrite the shared model store: raw datasets, processed JSONL, checkpoints you produce, logs, and small experiments.

### 5.1 Open a shell in `/training`

```bash
docker compose --profile tools run --rm -it training-stack bash
```

Create a layout that stays clear over time, for example:

```bash
mkdir -p data/raw data/processed runs/exp1
ls -la
```

Everything under **`/training`** persists in the **`training_data`** volume.

### 5.2 Read base weights from `/models`

Inside **`training-stack`**, **`/models`** is **read-only**. Point your script at **`/models/model.gguf`** (or another filename you copied there).

Example one-liner (checks that the file exists):

```bash
docker compose --profile tools run --rm training-stack \
  python -c "import os; print('ok', os.path.exists('/models/model.gguf'))"
```

### 5.3 Run a script from your clone

Mount the repo read-only and execute a script (create **`scripts/`** in your project if you like):

```bash
docker compose --profile tools run --rm \
  -v "$PWD:/repo:ro" \
  training-stack \
  python /repo/path/to/your_train.py
```

Install dependencies per session or extend **`src/training-stack/Dockerfile`**:

```bash
docker compose --profile tools run --rm -it training-stack bash -c \
  'pip install --no-cache-dir transformers datasets accelerate && python -c "print(\"deps ok\")"'
```

### 5.4 Promoting artifacts to the shared model volume

**training-stack** cannot write to **`/models`**. After you produce a new **`.gguf`** (or other artifact) under **`/training`**, copy it into **`model_data`** using a one-off container with a **writable** mount, for example:

```bash
docker run --rm \
  -v "<project>_training_data:/from:ro" \
  -v "<project>_model_data:/models" \
  alpine:3.20 \
  cp /from/runs/exp1/export.gguf /models/my-export.gguf
```

Replace paths with your real export path and **`<project>`** with your project name.

---

## 6. Back up your volumes

Before large experiments or upgrades:

```bash
./backup.sh
```

Archives appear under **`./backups/<timestamp>/`**. See [`README.md`](README.md) for details.

---

## 7. Troubleshooting

- **`Cannot connect to Ollama` from the host:** ensure **`./start-ollama.sh`** ran successfully and **`OLLAMA_PORT`** matches the URL you use (`11434` by default).
- **Permission errors in Ollama:** **`ollama-stack`** runs as user **`ollama`**; the entrypoint adjusts ownership of **`/models`** and **`/workspace`** on start.
- **Empty `training_data` in backups:** the volume is created when **`training-stack`** runs at least once with the mount.
- **Wrong volume name:** Compose prefixes volumes with the project name. List them with **`docker volume ls`** and match **`${project}_model_data`**, **`${project}_training_data`**, etc.
- **OpenClaw vs model files:** pulls still land on **`model_data`** via **`ollama-stack`**, not inside the **`openclaw`** container — see [OpenClaw and where models live](README.md#openclaw-and-where-models-live).

---

## Next steps

- Full volume and hygiene notes: [`README.md`](README.md) (including **OpenClaw and where models live**).
- Longer guided flow (OpenClaw, Ollama, `llama-model`, training probe): [`tutorial-full-stack-experiment.md`](tutorial-full-stack-experiment.md).
- Repository overview: [root `README.md`](../README.md).
