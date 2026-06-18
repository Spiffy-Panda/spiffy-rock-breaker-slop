# scripts/popup_number.gd — overview

**Source:** [`src/scripts/popup_number.gd`](../../../src/scripts/popup_number.gd) · `class_name PopupNumber` (extends `Node2D`). Instanced in code by `main.gd` on a break. **Status:** working.

A floating pop-up number (combat text). Spawned at a break point; drifts up and fades over 0.7s via a parallel tween, then frees itself. Pure tween, no physics. Replaced the old fly-to-scoreboard `score_bit.gd` when resources became instant.

## Fields

`text: String`, `color: Color`, `_alpha: float`, `_font_size: int`.

## Methods

- `popup(pos, label, col, font_size=22)` — place at `pos`; parallel-tween position up (−44px) and `_alpha` → 0; free on finish.
- `_draw()` — draws the string twice (dark backing + coloured front) with `ThemeDB.fallback_font`, alpha driven by `_alpha`.

## Used by

[`main.gd`](main.md) — `_break_node` spawns one showing `+<value>`.
