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

| Script | What it does |
|--------|----------------|
| **`./llama-model.sh`** | Runs **`llama-model`** inside **`llama-stack`** (writes into the shared **`model_data`** volume). With no arguments, runs **`llama-model list`**. Passes **`-it`** automatically when the first argument is **`download`** (TTY prompts). |
| **`./shell-llama.sh`** | Interactive **`bash`** in the **llama-stack** image. |

See **`src/llama-stack/Dockerfile`** and [README.md](README.md) for Meta license / GGUF notes.

---

## OpenClaw agents (repo-mounted)

| Script | What it does |
|--------|----------------|
| **`./add-agent.sh <name>`** | Creates **`custom-agents/<name>/SOUL.md`** with a minimal template (mounted as **`~/.openclaw/agents/<name>`** in the **openclaw** container). |
| **`./clone-agent.sh <name> <git-url>`** | **`git clone`** into **`custom-agents/<name>/`**. |

See **`custom-agents/README.md`**.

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

---

## Scripts not run by hand (internals)

- **`src/ollama-stack/docker-entrypoint.sh`** — used by the **ollama-stack** image (privilege drop, **`chown`** on volumes).
- **`src/openclaw-stack/docker-entrypoint.sh`** — first-run **`pnpm openclaw setup`** marker, then gateway command.

---

## More detail

- [README.md](README.md) — stacks, volumes, OpenClaw vs **`model_data`**, **`stop.sh`** notes  
- [Tutorial](tutorial.md) — experiments and training  
- [Llama 3.2 1B examples](examples-llama3.2-1b-instruct.md)
