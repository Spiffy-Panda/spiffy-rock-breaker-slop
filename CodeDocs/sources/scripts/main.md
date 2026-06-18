# scripts/main.gd — overview

**Source:** [`src/scripts/main.gd`](../../../src/scripts/main.gd) · attached to the `Main` node in `src/Main.tscn`. **Status:** working.

The game controller. Builds the entire scene in code from a minimal `Main.tscn` root (just this script on a `Node2D`) so there is no hand-authored scene tree to drift. Drives a three-screen run cycle and owns the play area, paddle, spawner, run timer, economy, and all three screens' UI.

## Three-screen state machine

`enum State { PLAY, SUMMARY, UPGRADE }`, tracked in `state`, toggled by `_set_state(s)`. Three `CanvasLayer`s: HUD (layer 1, play res/time/round + summary panel), the upgrade screen (layer 2), and chrome (layer 3, build number + Balance button — always on top and clickable on every screen). `_set_state` shows play HUD only in PLAY, the summary panel only in SUMMARY, the upgrade screen only in UPGRADE, and pauses/hides the paddle outside PLAY.

- **PLAY** — the run's whole field spawns at `_start_run` (up to `max_circles()`); **circles do NOT respawn** once broken, so `max_circles()` is the hard cap on earnings per run. Paddle follows the cursor and auto-smashes; broken nodes bank resources **instantly** with a `+N` pop-up. Ends when `round_time_left` hits 0 → `_end_run()`.
- **SUMMARY** — `_end_run()` clears the field and fills `_summary_label` (round, nodes broken, resources earned, total). Continue → `_on_continue()` → UPGRADE.
- **UPGRADE** — its own scene, [`UpgradeScreen`](upgrade_screen.md) (node-graph of squares + hover tooltips + Start Run). Start → `_on_start_run()` → `_start_run(round+1)` → PLAY.

## Tuning constants

`BASE_COOLDOWN=1.0` (s/smash at base rate), `NODE_HITS=4` (hits to break a base node), `BASE_RUN_HITS=5` (a fresh run = "time for 5 hits"), `HITS_PER_ROUND_TIME_LVL=2`, `RUN_TIME_EPSILON=0.1` (padding so the final scheduled smash lands before the clock hits 0 — without it the run ends the frame the last hit is due and cancels it), `BUILD_NUMBER` (shown bottom-right on every screen; bump every change per Rule 8).

`_start_run()` spawns the run's entire field up front (`max_circles()` circles). There is **no respawn** — broken circles are gone for the run, so `max_circles()` hard-caps earnings (the point of the Circle Count upgrade).

`MAX_LEVELS` (per-upgrade level caps: damage 8, size 6, fire_rate 8, count 12, value 10, round_time 8) shown as "cur / max" in the upgrade tooltip; `_on_buy` refuses past the cap.

**Economy (2026-06-17):** round 1 is the fixed anchor (~1 resource). Base stats: paddle half `26` (+6/lvl), `smash_cooldown` `1.0` (−0.08/lvl, floor 0.12), `max_circles` `4` (+2/lvl), `circle_value` `1` (+1/lvl). The grind fix is cost-only: `upgrade_cost = round(1 · 1.6^(lvl−1))` → 1, 2, 3, 4, 7, 10… (was `8 · 1.6^n`). That first point now buys your first upgrade; from round 2 the loop compounds (until the per-run circle cap / level caps bind). Projection tool: [`web_extras/balance.html`](../../../web_extras/balance.html) mirrors these formulas including the hard cap.

## State / stats

`resources`, `round_number`, `round_time_left`, per-run `run_breaks` / `run_earned`, `levels` dict.

## Derived stats (level → value)

`paddle_damage()`, `paddle_half()`, `smash_cooldown()`, `max_circles()`, `circle_value()`, `node_hp()` (= `NODE_HITS`), `run_hits()`, `round_length()` (= `run_hits()*BASE_COOLDOWN`), `upgrade_cost(key)`.

## Key methods

- `_ready()` — builds roots, paddle, UI; starts run 1.
- `_process(delta)` — PLAY only: cursor-glue + size/cooldown push to paddle, run clock; always refreshes the HUD. (No mid-run spawning — the field is fixed at run start.)
- `_on_smashed(area_rect)` — **square-vs-circle overlap** test (`_rect_circle_overlap`, uses each node's `radius`, not just its center point), apply `paddle_damage()`, break on death; tallies per-run smash/hit/target counters and logs a `smash` event.
- `_rect_circle_overlap(rect, c, r)` — closest-point-on-rect distance test; true if the disc intersects the square at all.
- `_on_open_balance()` — opens the balance page; on web `JavaScriptBridge.eval("window.open('balance.html')")`, else `OS.shell_open` the tracked `web_extras/balance.html`. Wired to the always-visible "Balance >" button (top-right).
- `_break_node(node)` — **banks resources instantly**, bumps per-run stats, spawns a `PopupNumber`, frees the node.
- `_build_ui` / `_build_summary_panel` — build the HUD/summary; the upgrade screen is instantiated here on its own layer.
- `_on_buy(key)` — guards `MAX_LEVELS`, spends, bumps level, logs `upgrade`, calls `_refresh_upgrade`.
- `_refresh_upgrade()` — builds the per-upgrade view-model and pushes it to the `UpgradeScreen`.
- `_stat_str(key, level)` — human-readable stat value at a hypothetical level for the tooltip's "current → next" line (mirrors the derived-stat formulas).

## Logging

Owns a [`GameLog`](game_log.md) instance (`_log`, built in `_ready`, closed in `_exit_tree`). Emits `run_start` / `smash` / `upgrade` / `run_end` / `open_balance` / `session_end` events (JSONL, LLM-targeted). Per-run counters `run_smashes` / `run_smash_hits` / `run_targets` feed the `run_end` aggregate.

## Depends on

`preload` of [`resource_node.gd`](resource_node.md), [`paddle.gd`](paddle.md), [`popup_number.gd`](popup_number.md), [`game_log.gd`](game_log.md), [`upgrade_screen.gd`](upgrade_screen.md). Connects `Paddle.smashed`, and the upgrade screen's `buy_requested` / `start_requested`. (The old fly-to-score `score_bit.gd` was removed when resources became instant; the inline upgrade panel was replaced by the `UpgradeScreen` scene.)
