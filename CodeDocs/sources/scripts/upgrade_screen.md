# scripts/upgrade_screen.gd — overview

**Source:** [`src/scripts/upgrade_screen.gd`](../../../src/scripts/upgrade_screen.gd) · `class_name UpgradeScreen` (extends `Control`). **Status:** working.

The UPGRADE screen as its **own scene**, not the old inline overlay panel. A node-graph of upgrade squares with faint connector lines; hovering a square shows an exact tooltip and clicking an affordable, non-maxed square buys it. Built/owned by `main.gd` on its own `CanvasLayer` (layer 2).

## It's a pure view

`main.gd` owns the economy; this script renders and emits. No formulas live here.

- **Signals:** `buy_requested(key)`, `start_requested()`.
- `build(defs)` — one-time: lays the squares out in a centered row (`SQUARE=96`, `GAP=56`) from `[{key,label,abbrev}]`, wires hover/click, records centers for the connector lines.
- `refresh(items, resources, round_number)` — per-open: updates money (`$ N`), the "Next run: Round N+1" subtitle, each square's level badge (`Lv N` / `MAX`) and border color, and re-shows the tooltip if one is hovered. `items` is the view-model from `main._refresh_upgrade()`: `{key,label,desc,level,max,maxed,cost,affordable,cur_str,next_str}`.

## Visuals / interaction

- Square border color encodes state: affordable (cyan `C_AFFORD`), can't-afford (red `C_LOCKED`), maxed (green `C_MAXED`), hovered (yellow `C_HOVER`).
- **Tooltip** (above the hovered square, screen-clamped): title `"<label>  (level / max)"`, the effect `desc`, a `cur_str -> next_str` line, and the cost as a ratio `"$ <money> / <cost>"` — green when affordable, red when not. Maxed shows `MAX LEVEL` and no cost.
- `_draw()` paints the dark background + connector lines (behind the square children).
- Start Run button, bottom-right → `start_requested`.

## Depends on / used by

Instantiated by [`main.gd`](main.md) via the `UpgradeScreenScript` preload; `main` connects both signals (`buy_requested → _on_buy`, `start_requested → _on_start_run`) and feeds `refresh()` from `_refresh_upgrade()`. Level caps come from `main.MAX_LEVELS`.
