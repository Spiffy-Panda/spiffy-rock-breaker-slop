# 00_PROJECT — architecture overview

Project-wide map of the BreakerClone codebase. Read before navigating `src/`. Indexed by [`../CODE-DESIGN.md`](../CODE-DESIGN.md).

## What the code does

Implements the incremental breaker loop described in [`../PROJECT-PITCH.md`](../PROJECT-PITCH.md): spawn nodes → paddle damages an area → broken nodes drop resources → resources buy upgrades → repeat.

## Engine / stack

- **Godot** (2D). The Godot project (`project.godot`, scenes, scripts) will live under `src/`.

## Structure (bare-loop milestone, built)

The scene is built entirely in code from a minimal `src/Main.tscn` root (just `main.gd` on a `Node2D`):

- [`scripts/main.gd`](sources/scripts/main.md) — controller + **three-screen state machine** (PLAY → SUMMARY → UPGRADE): play area, spawner, run timer, economy, all three screens' UI; wires the paddle and pop-ups.
- [`scripts/paddle.gd`](sources/scripts/paddle.md) — `Paddle`: follows cursor, auto-fires on cooldown, drawn as outline + cooldown-fill square.
- [`scripts/resource_node.gd`](sources/scripts/resource_node.md) — `ResourceNode`: static breakable circle with HP (4 hits) + drop value.
- [`scripts/popup_number.gd`](sources/scripts/popup_number.md) — `PopupNumber`: floating `+N` combat text on break.

Renderer is **GL Compatibility** (`project.godot`) for the widest web-export compatibility. No physics engine anywhere — AABB checks for the smash, tweens for the pop-up. Resources bank **instantly** on break (no fly-to-score animation).

## Web build

`src/export_presets.cfg` defines a `Web` preset (thread support off → servable by a plain static server). `utils/python/serve_web.py` serves `build/web/` with cross-origin-isolation headers; `.claude/launch.json` config `breaker-web` runs it for the preview. **Caveat:** Web export requires a *non-mono* Godot editor build — the installed `4.6.1.stable.mono` cannot export to Web (see `DEV-LOG.md`).

## I/O

- [`io/inputs.md`](io/inputs.md) — what the game reads.
- [`io/outputs.md`](io/outputs.md) — what the game writes.
