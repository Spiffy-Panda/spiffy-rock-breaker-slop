# PLAN — bare-loop

First playable milestone: prove the swat-break-collect-upgrade loop, plus a web build the preview can launch. See [PROJECT-PITCH.md](../PROJECT-PITCH.md) for the design.

## Goal

A bounded play area where circles spawn, an abstract auto-firing paddle (follows cursor, smashes on a cooldown) damages everything in its square area, broken circles fly to the scoreboard as resources, and six upgrades spend those resources. Runnable as an embedded web game via the preview launcher.

## Tasks

- [x] Godot project scaffolding under `src/` (`project.godot`, `Main.tscn`, GL Compatibility renderer for web).
- [x] Play area + bounded random circle spawner (up to `circle_count`).
- [x] Resource node (`resource_node.gd`): static, has HP + value, drawn as a circle, breaks at 0 HP.
- [x] Paddle (`paddle.gd`): follows cursor clamped to play area; DrawRect outline + fill square growing 0→full over the smash cooldown; auto-smash (AoE damage) at full, then reset.
- [x] Break → "score bit" particle (`score_bit.gd`) that tweens to the resource counter and adds value on arrival.
- [x] Round timer: counts down `round_length`; on zero, clear the field; resources persist. (Field is fixed per run — circles do **not** respawn mid-run; `max_circles()` is the per-run earnings cap.)
- [x] Economy + 6 upgrades (damage, size, rate of fire, circle count, circle value, round time) with escalating costs and per-upgrade level caps, bought from the dedicated `UpgradeScreen` scene (node-graph squares + hover tooltips), not an overlay panel.
- [x] HUD: resources, round timer, round number.
- [x] Web export preset (`export_presets.cfg`, thread support OFF so a plain static server works).
- [x] Static server util `utils/python/serve_web.py` (COOP/COEP headers, repo-root anchored).
- [x] `.claude/launch.json` config `breaker-web` so the preview serves the export.
- [x] Produce `build/web/` — done via `export_web.ps1` with the non-mono `Godot_std` build + `4.6.1.stable` templates; verified booting and running in-browser through the `breaker-web` preview.

## Notes

- No physics engine — static nodes, distance/AABB checks for the AoE smash, tweens for juice.
- Renderer = GL Compatibility for the widest web compatibility.
- Scene tree is built in code from a minimal `Main.tscn` root, so there's no hand-authored `.tscn` to drift.
