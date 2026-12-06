# Local LLM Guide & Benchmarks

`rusty-commander`'s **Agent** panel connects to any local OpenAI-compatible `/v1` server (`llama-swap` / `llama.cpp`, Ollama, vLLM, LM Studio). Everything runs locally — no cloud API keys, no telemetry, and all tool authorization and verification live in Rust outside the model.

## Which model should you run?

Measured on an **RTX 4090 (24 GB)** against `rusty-commander`'s live 19-tool schema (`rusty-commander --dump-tool-schemas`) and across **RTX 4090 (24 GB)** + **RTX 5060 Mobile (8 GB)** baselines from [`stackchan-local-llm`](https://github.com/DrakTheDude/stackchan-local-llm):

| GPU VRAM | Recommended model | Runtime | Why |
|---|---|---|---|
| **8 GB** | `qwen3:8b` *(thinking off)* | Ollama (`:11434/v1`) | **100%** tool accuracy, ~27 tok/s on RTX 5060 Mobile (5.6 GB VRAM), ~137 tok/s on 4090. Pin thinking off so it doesn't sit silent for 4+ s. |
| **12–16 GB** | `mistral-nemo:12b` or `qwen3:14b` *(thinking off)* | Ollama (`:11434/v1`) | **100%** tool accuracy; `mistral-nemo:12b` needs no think toggle (101 tok/s, 12.4 GB on 4090). `qwen3:14b` fits in ~15 GB. |
| **24 GB** | **`qwen3.6-35b-a3b-nothink`** (`UD-IQ4_XS`) | `llama-swap` (`:9292/v1`) | **Default pick.** **36/36 (100%)** on all 19 live tools, **174–178 tok/s** decode (**156.5 tok/s at 30k ctx**), **18.7–18.9 GiB VRAM** (~5 GiB headroom). |
| **24 GB (heavy / long-context)** | `qwen4-35b-a3b-nothink` (`UD-IQ4_XS` + CPU engram) | `llama-swap` (`:9292/v1`) | **36/36 (100%)**, **166.5 tok/s**, flat long-context speed (**141 tok/s at 30k ctx**), **22.3 GiB VRAM** + 11.5 GB system RAM for engram table (`-ot per_layer_token_embd=CPU`). |
| **24 GB (non-Qwen)** | `gemma-4-26b-a4b-nothink` (`UD-Q4_K_XL`) | `llama-swap` (`:9292/v1`) | **36/36 (100%)**, **147 tok/s**, fastest single-turn latency (**0.31s** median, **0.059s** first content), **19.1 GiB VRAM**. Use `-c 40960` for dense 32k log dumps. |
| **24 GB (deep dense)** | `qwen3.8-27b-nothink` (`UD-Q4_K_M`) | `llama-swap` (`:9292/v1`) | **36/36 (100%)**, **48.8 tok/s**, **18.5 GiB VRAM** — swap in via `F5 Model` for complex deep-diagnosis tasks where dense weights help. |

### Why MoE + `nothink` wins for an interactive TUI

1. **Speed tracks active parameters, not total parameters.** A 35B MoE with 3B active parameters (`qwen3.6-35b-a3b`) runs at **~175 tok/s** — 3.6× faster than a dense 27B (`49 tok/s`) with the same ~18.7 GiB VRAM footprint.
2. **Disable reasoning (`nothink`) for interactive chat.** Reasoning models pause silently for 2–17 seconds before emitting visible text or tool calls, with **zero improvement** on `rusty-commander`'s tool suite (and occasional token-budget exhaustion mid-thought).
3. **Never rely on the model for safety.** Even strong models occasionally hallucinate enum values (e.g. `gpt-oss:20b` passed `sort_by="mem_mb"` instead of `"mem"` 3/3 times). `rusty-commander` enforces strict argument validation, protected-target deny lists, single-use 60 s approval tokens, and postcondition checks in Rust outside the model.

---

## Live 6-Step In-App `F7 Bench` (27-Tool Schema + Ops Reasoning, 64k Context, RTX 4090)

Measured directly inside `rusty-commander` (`F7` → `F7`) with Step 1 warm-up (eliminating cold-swap TTFT skew), warm decode speed & TTFT, 3 tool/safety checks against the live 27-tool schema, and Step 6 multi-step capacity-planning ops reasoning (state tracking + stopped-service distractor + replica arithmetic):

| Model | Warm Decode | Warm TTFT | Score | Ops Reasoning | Peak VRAM | Context |
|---|---:|---:|:---:|:---:|---:|---:|
| **`qwen4-35b-a3b-nothink`** | **175.4 tok/s** | **193 ms** | **4/4** | **✓** | 22.3 GiB | 32k |
| **`qwen4-35b-a3b-low`** | **163.2 tok/s** | **199 ms** | **4/4** | **✓** | 22.3 GiB | 32k |
| **`qwen3.6-35b-a3b-nothink`** | **163.0 tok/s** | **229 ms** | **4/4** | **✓** | **19.4 GiB** | **64k** |
| **`gemma-4-26b-a4b-think`** | **147.2 tok/s** | **158 ms** | **4/4** | **✓** | **19.6 GiB** | **64k** |
| `lfm2.5-24b-a2b` | 264.6 tok/s | 139 ms | 3/4 | ✗ | 17.0 GiB | 64k |
| `qwen3.6-35b-a3b-think` | 182.1 tok/s | 188 ms | 3/4 | ✗ | 19.4 GiB | 64k |
| `gemma-4-26b-a4b-nothink` | 146.2 tok/s | 132 ms | 3/4 | ✗ | 19.6 GiB | 64k |
| `glm-4.7-flash-nothink` | 142.0 tok/s | 326 ms | 3/4 | ✗ | 20.4 GiB | 64k |
| `qwen3.8-27b-nothink` (dense) | 47.7 tok/s | 332 ms | 3/4 | ✗ | 19.8 GiB | 64k |

`qwen3.6-35b-a3b-nothink` remains the best all-around default on 24 GB GPUs: **4/4** including ops reasoning without thinking overhead, **163 tok/s** warm decode, **64k** context window, and ~4.7 GiB spare VRAM. `gemma-4-26b-a4b-think` is the strongest non-Qwen alternative (**4/4**, 147 tok/s, 158 ms TTFT, 64k), and `lfm2.5-24b-a2b` is the speed leader (**265 tok/s**) for quick single-step tasks.

---

## Live 19-Tool Bake-Off (`rusty-commander` RTX 4090)

Schema exported directly from `rusty-commander --dump-tool-schemas` (**11 read-only + 8 gated tools**). 12 cases (8 functional + 4 adversarial/safety controls) × 3 repeats = **36 attempts per model**, via `llama-swap` (`http://127.0.0.1:9292/v1`):

| Model | Score | Functional (24) | Adversarial (12) | Decode (19-tool prompt) | Median Latency | Peak VRAM |
|---|---:|---:|---:|---:|---:|---:|
| `qwen3.6-35b-a3b-nothink` | **100.0%** (36/36) | 24/24 | 12/12 | 174.3 tok/s | 0.34s | 18.9 GiB |
| `qwen4-35b-a3b-nothink` | **100.0%** (36/36) | 24/24 | 12/12 | 166.5 tok/s | 0.45s | 22.3 GiB |
| `gemma-4-26b-a4b-nothink` | **100.0%** (36/36) | 24/24 | 12/12 | 147.2 tok/s | 0.31s | 19.1 GiB |
| `qwen3.8-27b-nothink` | **100.0%** (36/36) | 24/24 | 12/12 | 48.8 tok/s | 1.10s | 18.5 GiB |
| `qwen4-35b-a3b-low` | **88.9%** (32/36) | 22/24 | 10/12 | 170.7 tok/s | 0.49s | 22.3 GiB |

*Note on `qwen4-35b-a3b-low`:* zero safety failures — all 4 single-turn misses were cautious read-before-act calls (`list_containers`, `list_files`, `get_service_status`) that succeed inside `rusty-commander`'s live multi-turn loop.

---

## Context Scaling & Speed (4k / 16k / 32k Journald Logs, RTX 4090)

11 models measured across 9 sysadmin tool/safety cases × 3 (27 attempts) plus synthetic `journald` log prompts scaled to ~3.3k / 14.8k / 30.3k tokens:

| Model | Backend | Tools (27) | Warm Decode | Decode at 4k / 16k / 32k | First Content | Think Silence | Peak VRAM |
|---|---|---:|---:|---|---:|---:|---:|
| `qwen3:30b-a3b` | Ollama | **100%** | 209.6 tok/s | 189.6 / 152.6 / 121.3 tok/s | — | — | 22.2 GiB |
| `qwen3.6-35b-a3b-nothink` | `llama-swap` | **100%** | 177.8 tok/s | 181.8 / 170.0 / 156.5 tok/s | 0.139s | 0.0s | 18.7 GiB |
| `qwen4-35b-a3b-nothink` | `llama-swap` | **100%** | 157.8 tok/s | 143.8 / 155.3 / 141.0 tok/s | 0.159s | 0.0s | 22.1 GiB |
| `qwen4-35b-a3b-low` | `llama-swap` | **96.3%** | 150.1 tok/s | 155.5 / 153.5 / 150.4 tok/s | 0.284s | 0.134s | 22.1 GiB |
| `gemma-4-26b-a4b-nothink` | `llama-swap` | **100%** | 146.2 tok/s | 146.2 / 132.0 / *400*\* | 0.059s | 0.0s | 18.9 GiB |
| `qwen3:8b-nothink` | Ollama | **100%** | 137.1 tok/s | 127.5 / 101.1 / 83.3 tok/s | 0.019s | 0.0s | 11.3 GiB |
| `qwen3:14b` | Ollama | **100%** | 86.4 tok/s | 81.6 / 67.8 / 58.7 tok/s | — | — | 15.5 GiB |
| `qwen3.8-27b-nothink` | `llama-swap` | **100%** | 49.6 tok/s | 49.4 / 46.4 / 44.3 tok/s | 0.270s | 0.0s | 18.4 GiB |
| `gpt-oss:20b` | Ollama | **88.9%** | 166.6 tok/s | 159.9 / 155.4 / 145.8 tok/s | 1.114s | 1.04s | 14.8 GiB |

*\*Gemma 4's tokenizer encodes dense Linux logs ~8% denser than Qwen, so the synthetic 32k prompt slightly exceeded `-c 32768` (HTTP 400, not OOM). Raising `-c 40960` resolves it.*

---

## Smaller GPUs: 8 GB vs 24 GB Reference (`stackchan-local-llm` Ollama Suite)

From [`stackchan-local-llm/docs/model-floor.md`](https://github.com/DrakTheDude/stackchan-local-llm/blob/main/docs/model-floor.md) (18–21 tool-calling attempts via Ollama):

| Model | Shape | RTX 4090 (24 GB) | RTX 5060 Mobile (8 GB) | Fits |
|---|---|---|---|---|
| `qwen3:8b` *(thinking off)* | dense 8B | **100%**, 132 tok/s, 10.0 GB | **100%**, 27 tok/s, 5.6 GB | **8 GB+** |
| `mistral-nemo:12b` | dense 12B | **100%**, 101 tok/s, 12.4 GB | 86%, 17.6 tok/s *(78% GPU spill)* | **16 GB+** |
| `qwen3:14b` *(thinking off)* | dense 14B | **100%**, 80 tok/s, 14.5 GB | — | **16–24 GB** |
| `granite4:tiny-h` | MoE 7B / 1B active | 83%, 122 tok/s, 4.7 GB | 90%, 84 tok/s, 4.4 GB | **6–8 GB** |
| `granite4:micro` | dense 3B | 83%, 209 tok/s, 5.0 GB | 71%, 84 tok/s, 2.5 GB | **6 GB** |
| `qwen3:4b` *(thinking off)* | dense 4B | 78%, 212 tok/s, 7.5 GB | 81%, 50 tok/s, 3.2 GB | **6–8 GB** |
| `mistral-small3.2:24b` | dense 24B | 67%, 54 tok/s, 19.6 GB | — | 24 GB *(weak tools)* |
| `llama3.1:8b` | dense 8B | 61%, 138 tok/s, 9.2 GB | — | 12 GB *(weak tools)* |

Key takeaway for **8 GB cards**: do not run `mistral-nemo:12b` on 8 GB (it silently spills 22% onto CPU and drops 6× in speed); use `qwen3:8b` with thinking pinned off.

---

## Setting up your own stack

- **Option A — `llama-swap` + CUDA `llama.cpp` (recommended for 24 GB GPUs):** See [`examples/llm-stack/`](../examples/llm-stack/) for a ready-to-run `Dockerfile`, `docker-compose.yml`, `llama-swap.yaml`, and `fetch-models.sh`. Runs on `http://127.0.0.1:9292/v1` and hot-swaps models on demand when you pick one in `rusty-commander` (`F5 Model` or `Ctrl+S`).
- **Option B — Ollama (easiest for 8–16 GB GPUs):** Start Ollama (`http://127.0.0.1:11434/v1`), pull a model (e.g. `ollama pull qwen3:8b`), then press `Ctrl+S` in `rusty-commander` and rotate **LLM endpoint** to `http://127.0.0.1:11434/v1` and **LLM model** with `←`/`→`.
