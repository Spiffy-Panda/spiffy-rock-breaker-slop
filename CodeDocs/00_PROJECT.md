# 00_PROJECT — architecture overview

Project-wide map of the BreakerClone codebase. Read before navigating `src/`. Indexed by [`../CODE-DESIGN.md`](../CODE-DESIGN.md).

## What the code does

Implements the incremental breaker loop described in [`../PROJECT-PITCH.md`](../PROJECT-PITCH.md): spawn nodes → paddle damages an area → broken nodes drop resources → resources buy upgrades → repeat.

## Engine / stack

- **Godot** (2D). The Godot project (`project.godot`, scenes, scripts) will live under `src/`.

## Structure (planned)

No code exists yet. As the bare-loop milestone is built, expect roughly:

- A main scene wiring the play area, paddle, node spawner, resource/economy state, and upgrade UI.
- A paddle node (area-of-effect damage zone).
- A node/breakable (circle with hit points and a drop value).
- A spawner controlling count and placement.
- An economy/upgrade layer holding resources and the five upgrade knobs (paddle damage, paddle size, circle count, circle value, round time).

Each of these gets a `CodeDocs/sources/<path>.md` overview when it lands, plus a row in `CODE-DESIGN.md`.

## I/O

- [`io/inputs.md`](io/inputs.md) — what the game reads.
- [`io/outputs.md`](io/outputs.md) — what the game writes.
