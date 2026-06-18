# BreakerClone

An incremental "breaker" game built in Godot. A paddle swats at resource nodes in a play area; broken nodes drop resources you collect and spend on upgrades that make the next round break more, faster.

Think *A Game About Feeding a Black Hole* or *Tiny Biomes* — the swat-break-collect-upgrade loop, with the paddle and upgrade tree as the things we iterate on. See [PROJECT-PITCH.md](PROJECT-PITCH.md) for the full design.

## For humans, where to read next

1. [PROJECT-PITCH.md](PROJECT-PITCH.md) — the design narrative and decisions table.
2. [PLAN.md](PLAN.md) — index of what's planned and what's done.
3. [DEV-LOG.md](DEV-LOG.md) — running log of *why* decisions were made (newest on top).
4. [CODE-DESIGN.md](CODE-DESIGN.md) — index into the code documentation; read before diving into `src/`.

Agents read [CLAUDE.md](CLAUDE.md) first — it carries the full working rule set.

## Folder layout

| Folder | What lives here |
|--------|-----------------|
| `plans/` | `PLAN-<slug>.md` — one forward-looking plan per slug, indexed by `PLAN.md`. |
| `src/` | The Godot game code and project. |
| `CodeDocs/` | Per-file code overviews mirroring `src/`, indexed by `CODE-DESIGN.md`. |
| `utils/` | Durable, promoted tooling scripts. See [utils/README.md](utils/README.md). |
| `scrap_scripts/` | Throwaway exploration scripts (gitignored). See `scrap_scripts/README.md`. |

## Working conventions (plain English)

- One canonical entry point per audience: `README.md` for humans, `CLAUDE.md` for agents.
- Docs and code stay in sync — change one tier, update its siblings (see `CLAUDE.md` Rule 3).
- No throwaway interpreter one-liners (`python -c …`); real logic goes in a script file (Rule 1).
- Every decision worth remembering gets a `DEV-LOG.md` entry before its commit.
- Machine-specific paths and identity rules live in `CLAUDE.local.md`, which is **not** committed.
