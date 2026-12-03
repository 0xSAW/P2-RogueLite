# Portal 2: Roguelite (Experimental Prototype)

> [!WARNING]
> **Early Experimental Prototype:** This project is an early-stage prototype and experiment built while exploring the recently leaked Portal 2 source code as a technical reference. Expect rough edges, unfinished mechanics, and rapid iteration.
>
> **Zero Valve Files / Legal Notice:** This repository contains **zero Valve game assets, maps, binaries, or proprietary source code**. It acts solely as a standalone mod wrapper and local build/launch tool that mounts and packs files from **your own legitimate Steam copy of Portal 2** at launch time. Not affiliated with or endorsed by Valve Corporation.

---

## Concept & Vision

**Portal 2: Roguelite** turns Portal 2's test chambers into fast, replayable, randomized runs:
- **Instant Puzzle Runs:** Jump straight from a clean main menu (`Play` / `Settings`) into a randomized sequence of pure Portal 2 test chambers (skipping story cutscenes and non-puzzle intro sections).
- **Live Split & Run Timer:** Real-time chamber timer and cumulative run timer displayed on the HUD.
- **Per-Chamber Perk Card Picker (v0.3):** At the start of every chamber, a custom C++ VGUI 3-card draft screen opens where you click a card (or press `1`, `2`, `3`) to pick a perk that stacks and persists across levels:
  - **Propulsion Boots** (`+25%` move speed per rank)
  - **Lunar Springs** (higher jumps / lower gravity)
  - **Overclocked Gun** (faster portal firing)
  - **Macro Portals** (larger portal gates)
  - **Kinetic Thrusters** (sharper mid-air strafe control)
  - **Quantum Ink** (place portals on non-portal surfaces)
- **Custom C++ VGUI Main Menu & Audio (v0.3):** Procedurally rendered Aperture Roguelite main menu (`Play Roguelite Run`, `Settings`, `Quit`) backed by compiled `client.dll` / `server.dll` hooks and the iconic Aperture radio loop.
- **Planned Features:** Cursed chambers/modifiers, meta-progression unlocks, and automated source patch scripts.

---

## Requirements

- **Windows** PC
- **Portal 2** installed via **Steam** (used locally for game binaries, VPK assets, soundcaches, and maps)

No Source SDK setup or manual file copying is needed—everything is assembled locally when you launch.

---

## Quick Start

1. Clone this repository anywhere on your machine.
2. Double-click **`launch.bat`** (or **`launch_debug.bat`** to open a live color-coded `console.log` Debug Terminal alongside the game).
3. On first launch, the launcher auto-detects your Steam Portal 2 folder (or asks you to enter its path, saving it only locally in gitignored `local_portal2_path.txt`), imports your local soundcaches, generates hardware-appropriate `cfg/video.txt`, and builds a local `pak01_dir.vpk`.
4. Click **Play** to drop straight into a randomized test chamber with the Dual Portal Gun and live timer.

---

## Repository Contents

- `launch.bat` / `launch_debug.bat` — Portable launcher (auto-detects or prompts for your Portal 2 install)
- `find_portal2.ps1` — Steam Registry & `libraryfolders.vdf` lookup helper
- `prepare_env.ps1` — Local-only environment setup (seed generation, soundcache import, VPK packing, hardware video config)
- `debug_terminal.ps1` — Live `console.log` viewer for debugging VScript and engine events
- `gameinfo.txt` — Standalone mod mount configuration (`|all_source_engine_paths|portal2`)
- `cfg/autoexec.cfg` — Mod console configuration
- `resource/ui/basemodui/` — Fallback VGUI menu layout (`Play` & `Settings`)
- `scripts/vscripts/` — Squirrel VScript randomizer, HUD timer, and perk bridge
- `bin/SHA256SUMS.txt` — SHA-256 verification hashes for locally compiled `client.dll` / `server.dll` (binaries stay excluded via `.gitignore`)
- `SECURITY.md` — Privacy, portability, and binary-verification rules
