# Custom agents

This directory is bind-mounted into the **openclaw** container at **`~/.openclaw/agents`** (see `docker-compose.yml`). Paths on disk match agent names inside the container (for example **`custom-agents/my-bot/`** → **`~/.openclaw/agents/my-bot`**).

| Command | Description |
|---------|-------------|
| **`./add-agent.sh <name>`** | Creates **`custom-agents/<name>/SOUL.md`** with a minimal template. Use only letters, digits, **`_`**, and **`-`** in **`<name>`**. |
| **`./clone-agent.sh <name> <git-url>`** | Clones a repository into **`custom-agents/<name>/`**. Requires **`git`** on the host. |

Each agent is usually a subdirectory with OpenClaw agent files (for example **`SOUL.md`**). After adding or changing files, restart or recreate the **openclaw** service (for example **`./restart.sh`**) if it is already running.

**Docs:** [Quick start](../docs/quick-start.md#openclaw-agents-repo-mounted), [stacks / volumes](../docs/README.md#helper-scripts-for-agents), root [README](../README.md).
