# scripts/main.gd — overview

**Source:** [`src/scripts/main.gd`](../../../src/scripts/main.gd) · attached to the `Main` node in `src/Main.tscn`. **Status:** working.

The game controller. Builds the entire scene in code from a minimal `Main.tscn` root (just this script on a `Node2D`) so there is no hand-authored scene tree to drift. Drives a three-screen run cycle and owns the play area, paddle, spawner, run timer, economy, and all three screens' UI.

## Three-screen state machine

`enum State { PLAY, SUMMARY, UPGRADE }`, tracked in `state`, toggled by `_set_state(s)` (shows/hides the time label, summary panel, upgrade panel, and the paddle; pauses the paddle outside PLAY).

- **PLAY** — circles spawn (up to `max_circles()`), paddle follows the cursor and auto-smashes; broken nodes bank resources **instantly** with a `+N` pop-up. Ends when `round_time_left` hits 0 → `_end_run()`.
- **SUMMARY** — `_end_run()` clears the field and fills `_summary_label` (round, nodes broken, resources earned, total). Continue → `_on_continue()` → UPGRADE.
- **UPGRADE** — the six upgrade buttons + a Start Run button. Start → `_on_start_run()` → `_start_run(round+1)` → PLAY.

## Tuning constants

`BASE_COOLDOWN=1.0` (s/smash at base rate), `NODE_HITS=4` (hits to break a base node), `BASE_RUN_HITS=5` (a fresh run = "time for 5 hits"), `HITS_PER_ROUND_TIME_LVL=2`.

## State / stats

`resources`, `round_number`, `round_time_left`, per-run `run_breaks` / `run_earned`, `levels` dict.

## Derived stats (level → value)

`paddle_damage()`, `paddle_half()`, `smash_cooldown()`, `max_circles()`, `circle_value()`, `node_hp()` (= `NODE_HITS`), `run_hits()`, `round_length()` (= `run_hits()*BASE_COOLDOWN`), `upgrade_cost(key)`.

## Key methods

- `_ready()` — builds roots, paddle, UI; starts run 1.
- `_process(delta)` — PLAY only: cursor-glue + size/cooldown push to paddle, timed spawn, run clock; always refreshes the HUD.
- `_on_smashed(area_rect)` — AABB-test nodes vs the paddle rect, apply `paddle_damage()`, break on death.
- `_break_node(node)` — **banks resources instantly**, bumps per-run stats, spawns a `PopupNumber`, frees the node.
- `_build_ui` / `_build_summary_panel` / `_build_upgrade_panel` / `_on_buy` / `_refresh_hud` / `_refresh_buttons`.

## Depends on

`preload` of [`resource_node.gd`](resource_node.md), [`paddle.gd`](paddle.md), [`popup_number.gd`](popup_number.md). Connects `Paddle.smashed`. (The old fly-to-score `score_bit.gd` was removed when resources became instant.)
