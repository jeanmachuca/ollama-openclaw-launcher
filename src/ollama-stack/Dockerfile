FROM ubuntu

RUN apt-get update && apt-get install -y curl zstd gosu && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL https://ollama.com/install.sh | sh

# Avoid 1000:1000 — reserved by the ubuntu base image's default user.
RUN groupadd --gid 10001 ollama \
  && useradd --uid 10001 --gid ollama --create-home --home-dir /home/ollama --shell /bin/bash ollama \
  && mkdir -p /home/ollama/.ollama/models /workspace /models \
  && chown -R ollama:ollama /home/ollama /workspace /models

COPY src/ollama-stack/docker-entrypoint.sh /docker-entrypoint.sh
RUN chmod +x /docker-entrypoint.sh

WORKDIR /workspace
ENV HOME=/home/ollama
# Default when /models is mounted (compose sets OLLAMA_MODELS; shared with llama-stack).
ENV OLLAMA_MODELS=/models

ENTRYPOINT ["/docker-entrypoint.sh"]
CMD ["ollama", "--help"]