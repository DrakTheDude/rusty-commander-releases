# Changelog

All notable changes to **rusty-commander** are documented in this file.
Versions follow semantic versioning (`MAJOR.MINOR.PATCH` — minor bumps add features, patch bumps fix bugs).

## [1.7.2] - 2026-12-10

### Added
- **Runtime & CLI display-mode controls:** Added `--color <auto|truecolor|256|16|ascii>`, `--ascii`, `-V`/`--version`, and `-h`/`--help` CLI flags plus a live **Display mode** selector in `Ctrl+S` Settings — letting you switch color depth or pure 7-bit ASCII on the fly (e.g. after `tmux attach` from a different terminal or over IPMI/serial links) without restarting.
- **Pure 7-bit ASCII mode & non-UTF-8 locale detection:** Automatically engages pure 7-bit ASCII borders (`+-|`), `#`/`=`/`.`, and `Marker::Custom('#')` charts when `LC_ALL`/`LC_CTYPE`/`LANG` is non-UTF-8 (`C`/`POSIX`) or `--ascii` is enabled.
- **Static `musl` Linux binaries & supply-chain verification:** Every release now ships statically linked `x86_64-linux-musl` and `aarch64-linux-musl` tarballs (zero glibc dependency — runs on RHEL/Rocky/Alma/Alpine/rescue ISOs) alongside `.deb` packages, plus `SHA256SUMS` and GitHub build provenance attestations.

### Fixed
- **Serial console & framebuffer (`fbcon`) bandwidth throttling:** Automatically switches the bottom headline ticker to `still` mode and throttles idle/job redraw polling to ≤ 2 Hz on Linux VT, serial (`vt100`/`vt220`), and ASCII consoles to prevent saturating 115200 baud serial lines.
- **Release install snippet glob collision:** Replaced wildcard `rusty-commander_*_amd64.deb` commands in generated release notes with exact versioned filenames and `sha256sum -c SHA256SUMS` verification.

## [1.7.1] - 2026-12-10

### Fixed
- **Ubuntu Server / Linux virtual console (`TERM=linux`) rendering:** Auto-detect terminal color depth (`TrueColor`, `256-color`, `16-color ANSI`) and console font limits at startup with zero GNOME or desktop dependencies.
  - Added a dedicated 16-color ANSI fallback for the **Ubuntu** theme on `TERM=linux` / serial / VM consoles (black ground, magenta menu/cursor highlights, yellow active borders, `Plain`/`Double` borders) and a hand-tuned 256-color palette for `xterm-256color` / `tmux` / SSH without `COLORTERM=truecolor`, preventing 24-bit RGB collapse to black backgrounds and red borders.
  - Replaced glyphs absent from Ubuntu Server's default console fonts (`Lat15-Fixed16` / `Uni2-Fixed16`) when running on a Linux VT: Performance and Agent graphs automatically switch from Braille (`U+2800..`) to crisp full-block bars (`Marker::Block`), eighth-block meters (`▏..▉`) map to `█`/`▒`/`░`, and headers, gate stripes, and markers avoid `#` placeholder glyphs.
- **Public release notes & changelog automation:** Added `CHANGELOG.md`, synced it to the public releases repository alongside an updated public `README.md`, and updated the GitHub Actions release workflow to publish per-version changelog notes automatically on every release.

## [1.7.0] - 2026-12-08

### Added
- **Native AMD `amdgpu` GPU & APU Telemetry:** Zero-subprocess `/sys/class/drm/card*/device/` and `hwmon/amdgpu` polling every 2 s alongside NVIDIA `nvidia-smi` across **Performance**, the **Agent** HUD, and the `get_gpu_status` tool.
  - Automatically detects unified-memory AMD APUs (such as Ryzen AI Max / Strix Halo Radeon 8060S) and reports the full **GTT** memory pool as primary plus **VRAM carve-out** in details, while discrete AMD GPUs report **VRAM**, along with GPU utilization, temperature, power draw, and clock frequency.
- **Durable Background Jobs (`--run-job`) & `Jobs` Panel (`F2 → Jobs`):**
  - Long-running file transfers (`F5` Copy, cross-filesystem `F6` Move, confirmed recursive `F8` Delete), `bg <cmd>` shell commands from the command line, and approved Agent file transfers `≥ 64 MiB` detach into self-spawned `setsid` worker processes (`rusty-commander --run-job`) that survive `Ctrl+Q`, terminal closes, and SSH disconnects.
  - Atomic JSON job state, throughput (MB/s), ETA, and shell logs stored under `~/.local/state/rusty-commander/jobs/`, monitored live in the bottom headline bar and the new **`F2 → Jobs`** panel (`F3` views shell logs, `Enter` jumps to transfer destinations, `F8` cancels running jobs or removes finished ones, `F7` clears done).

## [1.6.1] - 2026-12-06

### Changed
- Centered long-running job progress, Agent tool activity, benchmarks, and verdicts in the bottom headline bar.
- Added angled yellow/black hazard-stripe banners for approval and recursive delete gates, plus cleaner spacing around the inline approval pause icon.

## [1.6.0] - 2026-12-05

### Added
- Full input-line cursor navigation and editing (`Left`/`Right`, `Ctrl+Left`/`Right` word movement, `Home`/`End`, `Delete`, `Ctrl+W`, `Ctrl+U`) with horizontal panning on long commands.
- Terminal bracketed paste handling and system + OSC 52 clipboard copy/paste (`Ctrl+V`, `Ctrl+Y`).

## [1.5.1] - 2026-12-05

### Changed
- Classic Norton Commander theme contrast and popup polish.
- Expanded Agent to 30 tools (`find_files`, `copy_directory`, `delete_path`, cross-device `move_file`, `mkdir -p`).
- Routed completed action verdicts through the headline bar so the `agent>` prompt stays unobstructed, plus security and performance hardening.

## [1.5.0] - 2026-12-05

### Added
- Built-in **`F3 View`** read-only file viewer (line-numbered syntax highlighting with `W` wrap toggle and `F4` edit jump, rendered Markdown with `M` raw toggle, pure-Rust PNG/JPEG/GIF/WebP/BMP header inspection, and binary hex dump).
- **SSH Hosts** section in the **Network** panel parsed from `~/.ssh/config`.
- Agent QoL: auto-detected dynamic model context windows, automatic context compaction (+ `Ctrl+K`), prompt history recall (`Ctrl+E`/`Ctrl+X`), `Ctrl+Y` clipboard copy, and 6-step warm `F7 Bench` with headline progress and ops reasoning.

## [1.4.0] - 2026-12-05

### Added
- Full **Network** panel (live interfaces with 2-minute RX/TX graphs, SMB/NFS shares, and listening ports) and **Kubernetes** 4-level panel (**Contexts → Namespaces → Workloads → Pods**).
- 27-tool Agent with surgical `edit_text_file` unified-diff previews, `Ctrl+A` ("Ask Rusty") sibling-panel handoff, persistent chat and benchmark history, and automatic gating when no local LLM is reachable.

## [1.3.0] - 2026-12-05

### Added
- **`F9` Agent Telemetry & Bench Cockpit** (live `tok/s`, TTFT, GPU/VRAM/context gauges, Braille decode-speed graph, and `F7 Bench` leaderboard), centered full-screen Rusty HUD, `get_llm_status` tool, and bottom headline ticker bar.

## [1.2.0] - 2026-12-05

### Added
- Local LLM **Agent (Rusty)** panel with OpenAI-compatible SSE streaming, ephemeral approval-gated tools, IDE-style syntax highlighting, NVIDIA GPU/VRAM rows in **Performance**, and sample `llama-swap` stack.

## [1.1.0] - 2026-11-21

### Changed
- Renamed from `drax-commander` to **`rusty-commander`** with automatic migration of settings, history, and recent shares.

## [1.0.3] - 2026-11-21

### Added
- Screenshots and updated documentation on the public releases page.

## [1.0.2] - 2026-11-21

### Added
- **Windows host** CPU, RAM, and drives section in **Performance** when running under WSL.

## [1.0.1] - 2026-11-20

### Added
- Automated public releases repository publishing (`amd64` and `arm64` `.deb` packages).

## [1.0.0] - 2026-11-20

### Added
- Initial stable release: two-panel Norton Commander workspace with Files, Applications, Services, Containers, Processes, Performance, safe non-clobbering copy/move, measured recursive delete, and Ubuntu + Classic skins.
