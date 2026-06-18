# scripts/main.gd — overview

**Source:** [`src/scripts/main.gd`](../../../src/scripts/main.gd) · attached to the `Main` node in `src/Main.tscn`. **Status:** bare-loop milestone, working.

The game controller. Builds the entire scene in code from a minimal `Main.tscn` root (just this script on a `Node2D`) so there is no hand-authored scene tree to drift. Owns play area, paddle, spawner, round timer, economy, and the upgrade UI.

## Constants

- `PLAY_RECT: Rect2` — bounded play field.
- `SCORE_TARGET: Vector2` — world point the score bits fly to (under the resources label).
- `UPGRADE_DEFS: Array` — ordered `{key, label}` for the six upgrades; defines panel order.
- `SPAWN_INTERVAL: float` — seconds between spawn attempts.

## State

`resources: int`, `round_number: int`, `round_time_left: float`, `levels: Dictionary` (per-upgrade level, all start 1).

## Derived stats (level → value)

`paddle_damage()`, `paddle_half()`, `smash_cooldown()`, `max_circles()`, `circle_value()`, `node_hp()`, `round_length()`, `upgrade_cost(key)`.

## Key methods

- `_ready()` — builds node roots, paddle, UI; starts round 1.
- `_process(delta)` — glues paddle to cursor (clamped), pushes size/cooldown to paddle, time-based spawn up to `max_circles()`, ticks the round clock.
- `_on_smashed(area_rect)` — AABB test every node against the paddle rect, apply `paddle_damage()`, break on death.
- `_break_node(node)` — spawns a `ScoreBit` flying to `SCORE_TARGET`, frees the node.
- `_on_bit_arrived(value)` — banks resources, refreshes UI.
- `_build_ui()` / `_on_buy(key)` / `_refresh_hud()` / `_refresh_buttons()` — HUD + upgrade panel.

## Depends on

`preload` of [`resource_node.gd`](resource_node.md), [`paddle.gd`](paddle.md), [`score_bit.gd`](score_bit.md). Connects `Paddle.smashed` and `ScoreBit.arrived`.
