# scripts/paddle.gd — overview

**Source:** [`src/scripts/paddle.gd`](../../../src/scripts/paddle.gd) · `class_name Paddle` (extends `Node2D`). Instanced in code by `main.gd`. **Status:** working.

The abstract auto-firing AoE smasher. The player only moves it (Main glues `global_position` to the cursor). It charges a smash on a cooldown and fires automatically at full charge. Rendered as a `DrawRect` outline square plus a fill square that grows 0 → full as the cooldown charges, so the paddle is its own cooldown gauge.

## Signals

- `smashed(area_rect: Rect2)` — emitted when a smash fires; carries the square AoE in global space.

## Exports / fields

- `half_size: float` — half the side length (driven by Main from the size upgrade).
- `cooldown: float` — seconds to charge one smash (driven by Main from the rate-of-fire upgrade).
- `_charge: float` — internal 0..cooldown accumulator.
- `_flash: float` — brief post-smash white flash timer.

## Methods

- `_process(delta)` — advances charge; at full, resets and emits `smashed`; decays the flash; requests redraw.
- `_draw()` — fill square (charge), outline square, optional flash overlay.

## Used by

[`main.gd`](main.md) — sets `half_size`/`cooldown` each frame, connects `smashed`.
