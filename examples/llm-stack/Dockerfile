# =============================================================================
# llama-swap + official CUDA llama.cpp server for RTX 4090 (WSL2)
#
# Uses the upstream CUDA server image directly so builds take seconds and stay
# in lockstep with llama.cpp releases (Qwen4 engram/MTP, Gemma 4, Jinja tools).
# =============================================================================
FROM ghcr.io/ggml-org/llama.cpp:server-cuda

ARG LLAMA_SWAP_VERSION=v279

RUN curl -fL --retry 5 --retry-delay 2 \
      "https://github.com/mostlygeek/llama-swap/releases/download/${LLAMA_SWAP_VERSION}/llama-swap_${LLAMA_SWAP_VERSION#v}_linux_amd64.tar.gz" \
      -o /tmp/llama-swap.tgz \
    && tar xzf /tmp/llama-swap.tgz -C /usr/local/bin llama-swap \
    && chmod +x /usr/local/bin/llama-swap \
    && rm -f /tmp/llama-swap.tgz

# Unset base image LLAMA_ARG_HOST/PORT before execing llama-swap so they never
# interfere with llama-swap's per-model ${PORT} flags (note: setting them to ""
# makes llama-server error with "--host requires at least one address").
EXPOSE 9292
ENTRYPOINT ["/bin/sh", "-c", "unset LLAMA_ARG_HOST LLAMA_ARG_PORT; exec /usr/local/bin/llama-swap --config /config/llama-swap.yaml --listen 0.0.0.0:9292"]
