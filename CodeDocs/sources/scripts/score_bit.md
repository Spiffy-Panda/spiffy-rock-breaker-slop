# scripts/score_bit.gd — overview

**Source:** [`src/scripts/score_bit.gd`](../../../src/scripts/score_bit.gd) · `class_name ScoreBit` (extends `Node2D`). Instanced in code by `main.gd` when a node breaks. **Status:** working.

A "resource bit" — the collect beat. Pure tweened animation (no physics): flies from the break point along a quadratic Bezier to the scoreboard, then emits its value and frees itself.

## Signals

- `arrived(value: int)` — emitted on arrival at the scoreboard.

## Fields

`value: int`, `color: Color`.

## Methods

- `launch(start, target, drop_value, col)` — tween from `start` to `target` via a scattered midpoint over ~0.55s.
- `_arc(t, a, b, c)` — quadratic Bezier position update (tween_method callback).
- `_draw()` — small filled circle.

## Used by

[`main.gd`](main.md) — `_break_node` launches it; `_on_bit_arrived` banks the value.
