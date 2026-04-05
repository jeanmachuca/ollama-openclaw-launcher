# Examples: Llama 3.2 1B Instruct

Meta and Hugging Face often list this checkpoint as **`Llama3.2-1B-Instruct`** (or similar). In **[Ollama’s model library](https://ollama.com/library/llama3.2)** the same family is published under **tags** such as **`llama3.2:1b`** and quantized **`*-instruct-*`** variants (for example **`llama3.2:1b-instruct-q4_1`**). Use the **Ollama tag** in the commands below, not the Meta file name.

Prerequisites: repo root, Docker, **`./start-ollama.sh`** running (or **`ollama-stack`** up with **`OLLAMA_PORT`** if you changed the host port).

---

## 1. Pull and chat (`ollama-stack`)

Interactive shell:

```bash
./shell-ollama.sh
```

Inside the container:

```bash
ollama pull llama3.2:1b
ollama run llama3.2:1b "Summarize Docker Compose in one sentence."
```

**Alternative tags** (smaller/larger quantizations — see [ollama.com/library](https://ollama.com/library) for current names):

```bash
ollama pull llama3.2:1b-instruct-q4_1
ollama run llama3.2:1b-instruct-q4_1 "Hello."
```

Weights are stored on the **`model_data`** volume (`OLLAMA_MODELS=/models` in **`ollama-stack`**).

---

## 2. One-shot pull without a shell

```bash
docker compose --profile tools run --rm ollama-stack ollama pull llama3.2:1b
```

---

## 3. HTTP API from the host

Default URL: **`http://127.0.0.1:11434`**. If you set **`OLLAMA_PORT`** in **`.env`**, use that port instead.

**List models:**

```bash
curl -s "http://127.0.0.1:${OLLAMA_PORT:-11434}/api/tags"
```

**Generate (non-streaming):**

```bash
curl -s "http://127.0.0.1:${OLLAMA_PORT:-11434}/api/generate" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "llama3.2:1b",
    "prompt": "What is 2+2? Answer with one word.",
    "stream": false
  }'
```

Use the same **`"model"`** string you pulled (for example **`llama3.2:1b-instruct-q4_1`** if you chose that tag).

---

## 4. OpenClaw (uses the same Ollama API)

1. Start **`ollama-stack`** and pull the model (sections 1–2).
2. Start **`openclaw`** (profiles **`openclaw`** and/or **`tools`** per your `docker-compose.yml`).
3. In OpenClaw, choose a provider/model that points at your **Ollama** instance (**`OLLAMA_HOST`** defaults to **`http://ollama-stack:11434`** in Compose). Select **`llama3.2:1b`** (or the tag you pulled).

OpenClaw does **not** store Ollama weights; pulls still land in **`model_data`** on **`ollama-stack`**. See [README.md — OpenClaw and where models live](README.md#openclaw-and-where-models-live).

---

## 5. Meta `llama-model` CLI (`llama-stack`) — different IDs

The **`llama-model download --model-id …`** flow uses **Meta’s catalog IDs**, not Ollama tags like **`llama3.2:1b`**. For that path, use Meta’s documentation and **`llama-model list`** after:

```bash
docker compose --profile tools run --rm llama-stack llama-model list
```

This repository does not map **`Llama3.2-1B-Instruct`** to a single **`--model-id`** for you; use Ollama (**sections 1–4**) when you want **`ollama pull`** / **`llama3.2:1b`**.

---

## See also

- [README.md](README.md) — volumes, **`model_data`**, backups  
- [Tutorial](tutorial.md) — end-to-end flow  
- [tutorial-full-stack-experiment.md](tutorial-full-stack-experiment.md) — full lab (OpenClaw, Ollama, **`llama-model`**, **`training-stack`** + probe script)
