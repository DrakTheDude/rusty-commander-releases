# rusty-commander

A two-panel terminal workspace for Ubuntu and Debian, in the Norton Commander tradition: a menu
bar, two panels, a live command line and an F-key bar. The panels are not just files. Each one can show an AI agent, installed applications, Docker containers, files, network shares,
a performance monitor, processes or systemd services, and the F-keys change to match what is selected.

It runs in any terminal, including over SSH, and works with the keyboard or the mouse.

![Performance on a 56-core server, with the F2 panel picker open](screenshots/performance.png)

## Install

Download the `.deb` for your machine from [Releases](../../releases/latest): `amd64` for most
PCs and servers, `arm64` for ARM boards and servers. Then, from the folder you saved it in:

```bash
cp rusty-commander_*_amd64.deb /tmp/ && sudo apt install /tmp/rusty-commander_*_amd64.deb
```

(Copying to `/tmp` first only avoids a harmless apt notice about files in your home folder.)

Start it with `rusty-commander`, or from your desktop's app menu.

**Upgrade:** install the newer `.deb` the same way.
**Had drax-commander?** That was this app's old name. Installing rusty-commander replaces it,
and your settings, command history and recent shares move over on first start.
**Remove:** `sudo apt remove rusty-commander`

Needs Ubuntu 22.04 or newer, or Debian 12 or newer.

## The first five minutes

| key | does |
|---|---|
| Tab | switch between the two panels |
| Enter | open a folder, run an app, show a service's or container's logs |
| Backspace | up one folder |
| F1 | help: every key, in the app |
| F2 | choose what this panel shows |
| F3 | everything known about the selected item |
| F4–F8 | actions for the selected item; they change per panel and per item |
| F9 | layout: two panels, one wide panel with a live details pane, or one panel |
| F10 | search: type to filter the panel |
| Ctrl+O | hide the panels and use your shell; Ctrl+D brings them back |
| Ctrl+S | settings |
| Ctrl+Q or × | quit |

Anything typed and run with Enter goes to your shell, in the panel's folder.

**Two presses for anything destructive.** Delete, stop, kill, unmount: the first press arms
it (the row and key turn red), the same key again does it, any other key cancels. Deleting a
folder first measures it and shows what would go (files, size, the largest ones), and only
**D** deletes.

## Panels

- **Agent:** talk to a local OpenAI-compatible LLM (`llama-swap` / `llama.cpp`, Ollama, vLLM)
  right beside your panels, with Markdown and IDE-style syntax highlighting. Read-only system
  inspections run automatically; any mutating action (creating scripts, moving files, signalling
  processes, restarting services or containers) pauses inline with a preview and requires explicit
  approval (`Enter`/`F6` → `A`, never `Enter` reflex). Protected system targets are hard-denied.
  See [docs/local-llm.md](docs/local-llm.md) for measured model benchmarks (8 GB to 24 GB GPUs)
  and [examples/llm-stack/](examples/llm-stack/) for a ready-to-run Docker Compose stack and
  optional Windows WSL2 system tray.
- **Applications:** run (F5), edit a launcher (F4), uninstall (F8).
- **Containers:** Docker containers grouped by compose project; logs, a shell inside, start,
  restart, stop, remove.
- **Files:** copy (F5) and move (F6) through a "Copy X to:" dialog that never overwrites
  without asking; F7 new folder; F8 delete; F4 edit in your editor; Ctrl+F find by name. Mark
  several items with Insert (or `+` and a pattern such as `*.log`) and copy, move or delete
  them together.
- **Network:** type `\\server\share` (or `smb://server/share`) in the command line to open a
  network share; it is mounted for you if needed. The Network panel lists mounted and recent
  shares, and F8 unmounts.
- **Performance:** CPU per core, memory, NVIDIA GPU load & VRAM (when present), disks with their
  read/write, network. F9 shows a live graph of the selected one. On WSL it also shows the Windows
  PC itself: its CPU, all of its memory, and its drives.
- **Processes:** sort by CPU or memory; F8 asks a process to stop, F7 forces it.
- **Services:** start, restart, stop, enable or disable systemd units; Enter shows the logs; F4
  edits through an override.

Every action checks the result afterwards and says what is now true, not just that a command
ran.

## Screenshots

**Agent + Files** with a local `qwen3.6-35b-a3b-nothink` model (`llama-swap`) creating an
executable script through the approval gate, with IDE-style syntax highlighting, live Files
refresh, and the optional Windows WSL2 GPU tray monitor in the bottom right.

![Agent panel creating an executable script beside Files, with the Windows WSL2 LLM tray](screenshots/agent-files-tray.png)

**Performance (with live GPU & VRAM) + Agent** side by side in the Ubuntu skin — showing the
Windows host, NVIDIA GPU utilization and VRAM bar, WSL VM cores, and the persistent Agent chat.

![Performance panel with GPU and VRAM beside Agent in the Ubuntu skin](screenshots/agent-performance-ubuntu.png)

The same **Performance + Agent** workspace in the **Classic** Norton Commander blue skin (`Ctrl+T`).

![Performance and Agent panels in the Classic Norton Commander skin](screenshots/agent-performance-classic.png)

**Containers** in the Classic skin: a compose project opened, with F3 showing the container's
image, restart policy and mounts.

![Containers in the Classic Norton Commander skin](screenshots/containers-classic.png)

**Services** with the settings open (Ctrl+S): a failed unit at the top in red, the selected
unit's details on the right.

![Services with the settings popup](screenshots/services-settings.png)

## Settings

Ctrl+S (or click **≡ Settings**): your editor, the skin (Ubuntu or Classic Norton Commander
blue), the layout at start, how often panels refresh, hidden files, mouse, the headline bar,
whether copy and move ask first, and your local LLM endpoint and model. They are saved in `~/.config/rusty-commander/config.toml`.

## Feedback

Petr Draxler <petrdraxler@gmail.com>

## License

Free to use, at home or at work, and to pass on unmodified. It may not be sold, modified or
reverse engineered. See [LICENSE](LICENSE). The open-source components it includes keep their
own licenses, listed in [THIRD-PARTY-LICENSES](THIRD-PARTY-LICENSES) (also installed in
`/usr/share/doc/rusty-commander/`).
