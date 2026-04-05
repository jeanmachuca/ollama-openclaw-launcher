# Quick start: scripts

All commands below assume your **current working directory is the repository root** (where `docker-compose.yml` lives). Copy environment defaults once:

```bash
cp .env.example .env
# Edit .env for ports, keys, etc.
```

---

## OpenClaw stack (gateway + dependencies)

| Script | What it does |
|--------|----------------|
| **`./restart.sh`** | `docker compose --profile=openclaw up --build -d --remove-orphans --force-recreate` — (re)creates **openclaw** and, via **`depends_on`**, **ollama-stack**, **llama-stack**, **training-stack**. |
| **`./start.sh`** | Loops until **`./restart.sh`** succeeds (polls every 5s). Use after boot or when the stack was not up; waits for first-time setup inside the container before the gateway is ready. |
| **`./stop.sh`** | Stop services — see [Stopping](#stopping). |
| **`./setup.sh`** | Runs **`pnpm openclaw setup`** then **`pnpm openclaw onboard --install-daemon`** inside the **openclaw** container. Avoid running while the gateway is racing first-time setup; see comments in the script. |
| **`./doctor.sh`** | Runs **`pnpm openclaw doctor`** in the **openclaw** container. |
| **`./security-audit.sh`** | **`pnpm openclaw security audit --deep`** (container). |
| **`./security-fix.sh`** | **`pnpm openclaw security audit --fix`** (container). |

**Tailscale** sidecar: enable with Compose **`--profile tailscale`** when you `up` (see `docker-compose.yml`). It is not started by these shell scripts unless you add that profile to your compose command.

---

## Ollama only (API without the full OpenClaw profile)

| Script | What it does |
|--------|----------------|
| **`./start-ollama.sh`** | Starts **`ollama-stack`** (**`ollama serve`**) in the background, or **`-f` / `--foreground`** for logs in the terminal. Uses **`OLLAMA_PORT`** from `.env` (default **11434**). |
| **`./shell-ollama.sh`** | Interactive **`bash`** in the **ollama-stack** image (same as `docker compose --profile tools run --rm ollama-stack /bin/bash`). |

---

## Meta Llama CLI (llama-stack, shared `/models`)

These wrap **`docker compose --profile tools run … llama-stack`** so you do not need to type the full command. Downloads and CLI output go to the shared Docker volume **`model_data`** at **`/models`** (same tree **ollama-stack** uses for Ollama blobs and **`.gguf`** files).

| Script | What it does |
|--------|----------------|
| **`./llama-model.sh`** | Runs **`llama-model …`** inside **`llama-stack`**. With **no arguments**, runs **`llama-model list`**. Passes **`-it`** automatically when the **first** argument is **`download`** (TTY prompts for signed URL, etc.). **`./llama-model.sh --help`** prints usage. |
| **`./shell-llama.sh`** | Interactive **`bash`** in the **llama-stack** image (explore **`/models`**, run **`llama-model`** by hand, etc.). |

**Prerequisites:** Build the image at least once: `docker compose --profile tools build llama-stack`.

**Examples:**

```bash
./llama-model.sh
./llama-model.sh list
./llama-model.sh download --source meta --model-id <MODEL_ID>
./shell-llama.sh
```

See **`src/llama-stack/Dockerfile`** and [docs/README.md](README.md) (Meta license, GGUF, conversion notes).

---

## OpenClaw agents (repo-mounted)

**`./custom-agents/`** on the host is bind-mounted to **`~/.openclaw/agents`** in the **openclaw** container (`docker-compose.yml`). Each agent is usually a subdirectory (for example containing **`SOUL.md`**).

| Script | What it does |
|--------|----------------|
| **`./add-agent.sh <name>`** | Creates **`custom-agents/<name>/SOUL.md`** with a minimal template. **`<name>`** must use only letters, digits, **`_`**, and **`-`**. Fails if **`SOUL.md`** already exists. |
| **`./clone-agent.sh <name> <git-url>`** | Runs **`git clone <url> custom-agents/<name>/`**. Fails if **`custom-agents/<name>`** already exists. Requires **`git`** on the host. |

**After** adding or editing agents, restart or recreate **openclaw** (for example **`./restart.sh`**) so the running container picks up changes.

**Examples:**

```bash
./add-agent.sh research-assistant
./clone-agent.sh my-bot https://github.com/you/openclaw-agent-my-bot.git
```

See **`custom-agents/README.md`** and [docs/README.md](README.md#helper-scripts-for-agents).

---

## Data and backups

| Script | What it does |
|--------|----------------|
| **`./backup.sh`** | Archives named Docker volumes into **`./backups/<timestamp>/`** (`.tar.gz` per volume). Honors **`COMPOSE_PROJECT_NAME`** / `.env`. Optional **`BACKUP_ROOT`** for a different parent directory. Skips volumes that do not exist yet. |

---

## Stopping

| Command | What it does |
|---------|----------------|
| **`./stop.sh --all`** (or **`-a`**, **`all`**) | Full teardown: **`docker compose down --remove-orphans`**. |
| **`./stop.sh ollama-stack`** | Stops only the listed service(s); **`docker compose stop`**. Same for **`llama-stack`**, **`training-stack`**, **`openclaw`**, **`tailscale`**. |
| **`./stop.sh --help`** | Usage (no args also prints usage and exits with an error). |

---

## Typical flows

**Full OpenClaw stack (first time or after changes):**

```bash
./restart.sh
# or wait until ready:
./start.sh
```

**Ollama API only (e.g. `ollama pull`, HTTP API on localhost):**

```bash
./start-ollama.sh
```

**Back up volumes before an upgrade:**

```bash
./backup.sh
```

**Tear everything down:**

```bash
./stop.sh --all
```

**Meta `llama-model` (list / download; shared `model_data`):**

```bash
docker compose --profile tools build llama-stack   # once
./llama-model.sh
```

**Scaffold or clone an OpenClaw agent:**

```bash
./add-agent.sh my-agent
# or: ./clone-agent.sh my-agent https://github.com/org/agent-repo.git
./restart.sh   # if openclaw is already running
```

---

## Scripts not run by hand (internals)

- **`src/ollama-stack/docker-entrypoint.sh`** — used by the **ollama-stack** image (privilege drop, **`chown`** on volumes).
- **`src/openclaw-stack/docker-entrypoint.sh`** — first-run **`pnpm openclaw setup`** marker, then gateway command.

---

## More detail

- [README.md](README.md) — stacks, volumes, OpenClaw vs **`model_data`**, **`stop.sh`** notes, **`llama-model.sh`** / agent helpers  
- [Tutorial](tutorial.md) — experiments and training  
- [Full-stack experiment tutorial](tutorial-full-stack-experiment.md) — OpenClaw, Ollama, **`llama-model`**, **`training-stack`**, and [`probe_stack.py`](../src/training-stack/examples/training-experiment/probe_stack.py)  
- [Llama 3.2 1B examples](examples-llama3.2-1b-instruct.md)
