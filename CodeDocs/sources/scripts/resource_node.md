# scripts/resource_node.gd — overview

**Source:** [`src/scripts/resource_node.gd`](../../../src/scripts/resource_node.gd) · `class_name ResourceNode` (extends `Node2D`). Instanced in code by `main.gd`. **Status:** working.

A breakable resource node. Static — no physics. It sits, takes damage from the paddle's smash, and breaks at 0 HP. Drawn as a circle that reddens and shrinks as it loses HP. Base HP is set by `main.gd`'s `node_hp()` = `NODE_HITS` (4 base-damage hits to break).

## Fields

`radius: float`, `max_hp: float`, `hp: float`, `value: int`, plus `FULL_COLOR` / `HURT_COLOR` constants.

## Methods

- `setup(pos, hp_amount, drop_value)` — place + initialize HP and drop value.
- `apply_damage(amount) -> bool` — subtract HP, redraw; returns `true` if this hit broke it.
- `_draw()` — circle whose colour lerps full→hurt and whose radius shrinks with HP.

## Used by

[`main.gd`](main.md) — spawns nodes, AABB-tests them against the paddle rect, calls `apply_damage`.
