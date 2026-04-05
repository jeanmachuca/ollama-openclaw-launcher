# Docker stacks and model weights

**Quick start (scripts):** [quick-start.md](quick-start.md)

**Tutorial (step-by-step):** [Experimenting with models and training](tutorial.md)

**Full-stack lab:** [OpenClaw + Ollama + llama-model + training-stack](tutorial-full-stack-experiment.md)

**Examples:** [Llama 3.2 1B Instruct (Ollama tags, API, OpenClaw)](examples-llama3.2-1b-instruct.md)

Compose services live in `docker-compose.yml` under **profile `tools`**. Named Docker volumes are prefixed with the Compose **project name** (directory name by default, or `COMPOSE_PROJECT_NAME` in `.env`). Inspect with `docker compose config | grep '^name:'` or `docker volume ls`.

| Service | Role | Volumes (named → path in container) |
|---------|------|-------------------------------------|
| **ollama-stack** | [Ollama](https://ollama.com/) API via `ollama serve` | **`model_data` → `/models`** (shared), `ollama_workspace` → `/workspace` |
| **llama-stack** | Meta **`llama-model`** CLI (`llama-models` package) | **`model_data` → `/models`** (same volume as Ollama), `llama_workspace` → `/workspace` |
| **training-stack** | Python toolbox for datasets / fine-tuning / training scripts | **`training_data` → `/training`**, **`model_data` → `/models`** (read-only) |
| **openclaw** | [OpenClaw](https://github.com/openclaw/openclaw) gateway (profiles **`openclaw`** + **`tools`**) | **`openclaw_home` → `/home/openclaw`**, **`./custom-skills` → `~/.openclaw/skills`**, **`./custom-agents` → `~/.openclaw/agents`** — see [OpenClaw and where models live](#openclaw-and-where-models-live) |

**Shared models:** **`ollama-stack`** and **`llama-stack`** use the **`model_data`** Docker volume at **`/models`**. Ollama is configured with **`OLLAMA_MODELS=/models`** so its blobs and manifests live alongside **`.gguf`** files and Meta CLI output. The **`ollama-stack`** entrypoint **`chown`s** `/models` to user **`ollama`** so the daemon can write; **`llama-stack`** still runs as root and can read/write the same tree.

**OpenClaw** does **not** mount **`model_data`**; it reaches Ollama over the network. Model **weights** from **`ollama pull`** (or API pulls) are stored only in **`ollama-stack`** on **`model_data`** — not inside the OpenClaw container filesystem. Details: [OpenClaw and where models live](#openclaw-and-where-models-live).

**Migrating from an older layout:** If you previously used a separate **`ollama_models`** volume, copy its contents into **`model_data`** (or re-pull models after this change). Old unused volumes can be removed with `docker volume rm` once you no longer need them.

---

## Ollama (`ollama-stack`)

- **Start the API** (default host port **11434**, configurable with **`OLLAMA_PORT`** in `.env`):

  ```bash
  ./start-ollama.sh
  ```

  Foreground (logs in terminal): `./start-ollama.sh -f` or `./start-ollama.sh --foreground`.

- **Shell** in the image (repo root):

  ```bash
  ./shell-ollama.sh
  ```

  Equivalent:

  ```bash
  docker compose --profile tools run --build --rm ollama-stack /bin/bash
  ```

- **Model files** use the shared **`model_data`** volume at **`/models`** (`OLLAMA_MODELS=/models`). The process runs as user **`ollama`** (UID **10001**), not root; see `src/ollama-stack/docker-entrypoint.sh`.

- **Workspace** (agent/runtime output) is **`ollama_workspace`** mounted at **`/workspace`** (Compose `working_dir`).

- **Concrete commands** for **Llama 3.2 1B Instruct**–class models (Ollama tags **`llama3.2:1b`**, API **`curl`**, OpenClaw): [examples-llama3.2-1b-instruct.md](examples-llama3.2-1b-instruct.md).

### Stopping services (`stop.sh`)

- **Entire project** — `docker compose down --remove-orphans`:

  ```bash
  ./stop.sh --all
  ```

  Short forms: **`./stop.sh -a`** or **`./stop.sh all`**.

- **Specific services only** — `docker compose stop <name> …` (containers stop; compose project and volumes remain):

  ```bash
  ./stop.sh ollama-stack
  ./stop.sh openclaw tailscale
  ```

  Allowed names: **`ollama-stack`**, **`llama-stack`**, **`training-stack`**, **`openclaw`**, **`tailscale`**. **`./stop.sh --help`** prints usage (running **`./stop.sh`** with no arguments also shows usage and exits with an error).

---

## OpenClaw and where models live

The **`openclaw`** service runs the OpenClaw gateway from **`src/openclaw-stack/`** (build) and joins the same Docker network as **`ollama-stack`** (`openclaw-network`). Compose sets:

- **`OLLAMA_HOST`** default **`http://ollama-stack:11434`** — OpenClaw talks to the **Ollama API in the `ollama-stack` container**, not to a daemon on your host.
- Persisted OpenClaw **config, onboarding, and home-dir state** → volume **`openclaw_home`** mounted at **`/home/openclaw`**.
- Optional skills → bind mount **`./custom-skills`** → **`/home/openclaw/.openclaw/skills`**.
- Optional agents → bind mount **`./custom-agents`** → **`/home/openclaw/.openclaw/agents`** (one subdirectory per agent; see [Helper scripts for agents](#helper-scripts-for-agents)).

### Helper scripts for agents

From the repo root (same pattern as [quick-start.md](quick-start.md)):

| Script | Purpose |
|--------|--------|
| **`./add-agent.sh <name>`** | Creates **`custom-agents/<name>/SOUL.md`** with a short template. Name: letters, digits, **`_`**, **`-`** only. |
| **`./clone-agent.sh <name> <git-url>`** | Clones a Git repo into **`custom-agents/<name>/`**. |

After adding or changing files under **`custom-agents/`**, restart or recreate the **openclaw** service so the gateway sees updates. More context: [custom-agents/README.md](../custom-agents/README.md).

### Where downloaded model weights are stored

| Action | Where it is stored |
|--------|---------------------|
| **`ollama pull`** / Ollama HTTP API download (including when triggered **through OpenClaw** using **`OLLAMA_HOST`**) | **`ollama-stack`** only: named volume **`model_data`** at **`/models`** (`OLLAMA_MODELS=/models`). This is the durable library of Ollama blobs/manifests. |
| OpenClaw app config, credentials, local state | Volume **`openclaw_home`** at **`/home/openclaw`** — **not** the model weights. |

The **`openclaw`** service does **not** mount **`model_data`**. A compose env such as **`OPENCLAW_MODELS=/models`** refers to a path **inside the OpenClaw container**; it is **not** automatically the same disk as Ollama’s **`model_data`** unless you add an explicit **`model_data:/models`** mount to **`openclaw`** (usually unnecessary if all pulls go through **Ollama**).

**Summary:** Running OpenClaw does **not** duplicate the model store. **All Ollama-managed weights** live under **`model_data`** via **`ollama-stack`**. Back up **`model_data`** (and **`openclaw_home`** if you care about OpenClaw state) — see [Volume backups](#volume-backups).

Optional **Tailscale** sidecar (**`--profile tailscale`**) uses **`network_mode: service:openclaw`** so the gateway shares OpenClaw’s network namespace; see comments in `docker-compose.yml`.

---

## Training (`training-stack`)

Use this service for **datasets, fine-tuning scripts, experiment outputs, and checkpoints** that should **not** live in the shared model cache. Everything you write under **`/training`** persists in the Docker volume **`training_data`**.

| Path in container | Volume | Access |
|-------------------|--------|--------|
| **`/training`** | `training_data` | Read-write (default `working_dir`) |
| **`/models`** | `model_data` | **Read-only** — use for base GGUF / shared weights during training |

The image is **Python 3.12** (slim) with **git** and **ca-certificates**. Install extra packages inside a run, or extend `src/training-stack/Dockerfile` / add a `requirements.txt` in your project.

### Build

```bash
docker compose --profile tools build training-stack
```

### Interactive shell (`/training` is the current directory)

```bash
docker compose --profile tools run --rm -it training-stack bash
```

### Run a script from the repo (mount the repo as read-only)

```bash
docker compose --profile tools run --rm -v "$PWD:/repo:ro" training-stack \
  python /repo/path/to/train.py
```

Mount **`/repo`** (not **`/src`**) so paths inside the container match your tree: **`/repo/src/training-stack/...`**, not a confusing **`/src/src/...`**.

Bundled example (lists **`/models`**, hits Ollama **`/api/tags`**, writes **`/training/runs/probe-stack-output.json`**):

```bash
docker compose --profile tools run --rm -v "$PWD:/repo:ro" training-stack \
  python /repo/src/training-stack/examples/training-experiment/probe_stack.py
```

Copy or generate datasets into **`/training`** (or a subdirectory such as **`/training/data`**) so they land on **`training_data`**.

### Read base models in training

Scripts can open files under **`/models`** (e.g. a **`.gguf`** copied there for llama.cpp–style tooling). You **cannot** write to **`/models`** from this service; put trained artifacts under **`/training`** instead, then copy into **`/models`** later if needed (e.g. via **`ollama-stack`** or a one-off `docker compose run` with a writable `model_data` mount).

### One-shot: Python REPL

```bash
docker compose --profile tools run --rm -it training-stack python
```

### Optional: install deps for a session

```bash
docker compose --profile tools run --rm -it training-stack bash -c \
  'pip install --no-cache-dir torch --index-url https://download.pytorch.org/whl/cpu && python your_script.py'
```

(Adjust packages and indexes for your hardware and framework; the container runs as **root**, consistent with **`llama-stack`**.)

---

## Volume backups

```bash
./backup.sh
```

Writes **`./backups/<YYYYMMDD_HHMMSS>/`**, one **`.tar.gz` per volume** that exists: `ollama_workspace`, `model_data` (Ollama + shared weights), `llama_workspace`, `training_data`, `openclaw_home` (OpenClaw config/state), `tailscale_state` (if used). Optional: **`BACKUP_ROOT`** to change the parent directory. The `backups/` folder is gitignored.

---

# GGUF weights (`model_data`)

Place a **Llama 3.2** (or compatible) **GGUF** checkpoint in the Docker **`model_data`** volume using the file name from **`MODEL_FILENAME`** in `.env` (default: **`model.gguf`**).

## Where to get a `.gguf` file

Weights are **not** in this repository (large files; see `.gitignore`).

- **Hugging Face** is the usual place to download a **`.gguf`** build: search for the model family you want (e.g. Llama 3.2) and **GGUF**, open the model page, use the **Files** tab, and download a **`.gguf`** artifact. For gated Meta models you must **log in** and **accept the license** on that page before downloading.
- **Meta** is the **licensor** of Llama; official distribution for developers often goes **through Hugging Face** (e.g. under the `meta-llama` organization). Meta does not always ship a ready-made **`.gguf`** on a separate “Meta-only” download page — **GGUF** is produced for **llama.cpp** and is commonly published on HF by Meta or by reputable conversion/quantization repos.

## Verifying downloads (supply chain hygiene)

- **Prefer official or well-known publishers** on Hugging Face (e.g. `meta-llama` for Llama, or established GGUF mirrors with clear provenance and many downloads). Avoid unknown mirrors or “one-click” sites.
- **Download from the real model URL** on **`huggingface.co`** (browser or `huggingface-cli`), not untrusted pasted links.
- **Check the artifact**: you want a **`.gguf`** file of **roughly the size** described on the model card for that quantization (e.g. Q4). A “model” that is only a few kilobytes is not a real checkpoint.
- **Checksums**: if the publisher lists **SHA256**, verify after download (e.g. `shasum -a 256 your-model.gguf` on macOS) and compare.
- **Do not run** random scripts or installers bundled alongside weights unless you trust the publisher; for this stack you only need the **`.gguf`** in the volume.
- **Risk in context**: a `.gguf` is **data** consumed by inference engines such as **llama.cpp**, not a macOS app you execute by double-clicking. The usual risks are **wrong/broken files**, **phishing / fake download pages**, or **trusting the wrong repo** — the same hygiene as any large download from the internet.

## Meta `llama-model` CLI (Docker, no host install)

The **`llama-stack`** image installs Meta’s **`llama-models`** CLI. It mounts **`model_data`** at **`/models`** (read-write) and uses **`llama_workspace`** at **`/workspace`** as the working directory.

**Repo helpers** (from the repository root; see [quick-start.md](quick-start.md)):

| Script | Purpose |
|--------|--------|
| **`./llama-model.sh`** | Runs **`llama-model`** in the container. No arguments → **`llama-model list`**. Adds **`-it`** automatically when the first argument is **`download`** (TTY prompts). **`./llama-model.sh --help`** prints usage. |
| **`./shell-llama.sh`** | Interactive **`bash`** in **llama-stack** (same image as above). |

Examples:

```bash
docker compose --profile tools build llama-stack
./llama-model.sh
./llama-model.sh list
./llama-model.sh download --source meta --model-id <MODEL_ID>
```

Equivalent raw Compose (if you prefer not to use the scripts):

```bash
docker compose --profile tools run --rm llama-stack llama-model list
docker compose --profile tools run --rm -it llama-stack llama-model download --source meta --model-id <MODEL_ID>
```

Use **`-it`** for `download` when the CLI prompts for a signed URL or other input (the **`./llama-model.sh`** wrapper does this when **`download`** is the first argument).

Use the **signed URL** from Meta when prompted. Outputs are usually **not** GGUF; convert or add a **`.gguf`** as described above.

## Example: copy a GGUF into `model_data`

Replace **`<project>`** with your Compose project name (same prefix as in `docker volume ls`, e.g. `ollama-openclaw-launcher`):

```bash
docker run --rm \
  -v "<project>_model_data:/models" \
  -v "$PWD:/host:ro" \
  alpine:3.20 \
  cp /host/your-model.gguf "/models/${MODEL_FILENAME:-model.gguf}"
```

Or copy from the host without `MODEL_FILENAME`:

```bash
docker run --rm \
  -v "<project>_model_data:/models" \
  -v "$PWD:/host:ro" \
  alpine:3.20 \
  cp /host/your-model.gguf /models/model.gguf
```

Do **not** commit `.gguf` files to git (see `.gitignore`). Optional local copies under `docs/models/` are ignored except a small `README` there—see `docs/models/README.md`.
