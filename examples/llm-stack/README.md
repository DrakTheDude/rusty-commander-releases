# Sample Local LLM Stack (`llama-swap` + CUDA `llama.cpp`)

Ready-to-run OpenAI-compatible local inference stack for `rusty-commander`'s **Agent** panel on `http://127.0.0.1:9292/v1` (tuned for a 24 GB NVIDIA GPU; for 8–16 GB GPUs see [docs/local-llm.md](../../docs/local-llm.md)).

## Architecture
- **Runtime:** Official `ghcr.io/ggml-org/llama.cpp:server-cuda` + `llama-swap` (no C++ compilation; container builds in a few seconds).
- **Exclusive swap group:** Only one model stays loaded on the GPU at a time; picking another model in `rusty-commander` (`F5 Model` or `Ctrl+S`) automatically unloads the previous one, and idle models unload after `ttl: 300` seconds.
- **Standard flags:** `-ngl 999 --flash-attn on --jinja -ctk q8_0 -ctv q8_0 -c 32768 --metrics`.
- **Qwen4 engram handling:** `-ot per_layer_token_embd=CPU` keeps the 11.5 GB n-gram embedding table in system RAM while all 35B-A3B layers + MTP head run 100% in VRAM.

## Quick start

```bash
cd examples/llm-stack

# 1. Download a GGUF into ./models/ (recommended default: qwen36)
./fetch-models.sh qwen36      # Qwen3.6-35B-A3B UD-IQ4_XS (17.7 GB — default)
# Optional alternatives:
# ./fetch-models.sh qwen4     # Qwen4-35B-A3B UD-IQ4_XS (20.5 + 11.5 GB)
# ./fetch-models.sh gemma4    # Gemma-4-26B-A4B-it UD-Q4_K_XL (17.0 GB)
# ./fetch-models.sh qwen38    # Qwen3.8-27B UD-Q4_K_M dense (16.6 GB)

# 2. Build and start llama-swap on http://127.0.0.1:9292/v1
docker compose up -d --build

# 3. Verify health & model list
curl -s http://127.0.0.1:9292/health
curl -s http://127.0.0.1:9292/v1/models
```

In `rusty-commander`, the top bar **`● llm`** badge turns green automatically once `:9292/v1` is reachable. Press **`F2`** → **Agent** to chat, **`F5`** to switch models, or **`Ctrl+S`** to point at another endpoint (such as Ollama on `http://127.0.0.1:11434/v1`).

To free VRAM immediately without stopping the container:

```bash
curl -X POST http://127.0.0.1:9292/unload
```

## Windows WSL2 system tray (optional)

If you run the stack under WSL2 on Windows, [`tray/`](tray/) includes a lightweight WinForms system-tray monitor (no compiler or installer needed):
- Shows a coloured status dot (grey stopped, green idle, orange model hot in VRAM, red unhealthy), loaded model name, and live GPU VRAM/temperature/utilization.
- Right-click (or left-click) to **Start**, **Stop**, **Unload model (free VRAM now)**, **Watch llama-swap logs**, or open the `llama-swap` web UI.

```powershell
# Launch now (from PowerShell on Windows):
powershell -ExecutionPolicy Bypass -File \\wsl.localhost\Ubuntu\<path-to>\examples\llm-stack\tray\commander-tray.ps1

# Or install/uninstall as a windowless logon item in shell:startup:
powershell -ExecutionPolicy Bypass -File \\wsl.localhost\Ubuntu\<path-to>\examples\llm-stack\tray\install-commander-tray.ps1
powershell -ExecutionPolicy Bypass -File \\wsl.localhost\Ubuntu\<path-to>\examples\llm-stack\tray\install-commander-tray.ps1 -Uninstall
```
