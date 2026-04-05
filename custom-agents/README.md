# Custom agents

This directory is bind-mounted into the **openclaw** container at `~/.openclaw/agents`.

- **Add a new agent (template):** `./add-agent.sh <name>`
- **Add an agent from Git:** `./clone-agent.sh <name> <git-url>`

Each agent is typically a subdirectory with OpenClaw agent files (for example `SOUL.md`). After adding files, restart or recreate **openclaw** if it is already running.

See the main [README.md](../README.md) and [Quick start](../docs/quick-start.md) for stack context.
