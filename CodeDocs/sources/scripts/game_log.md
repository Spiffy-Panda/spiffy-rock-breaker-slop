# scripts/game_log.gd — overview

**Source:** [`src/scripts/game_log.gd`](../../../src/scripts/game_log.gd) · `class_name GameLog` (a `RefCounted`). **Status:** working.

A JSONL event logger, **designed for LLM consumption**. Owned by `main.gd` (built in `_ready` via the `GameLogScript` preload, closed in `_exit_tree`).

## Why JSONL (the format decision)

Weighed against the alternatives with LLM analysis in mind:

- **Plain text** — unstructured; an LLM must parse free-form lines, no schema guarantee.
- **YAML** — readable but poor for append/streaming (`---` multi-doc or a growing list), and indentation-sensitivity makes a crash-truncated tail hard to recover.
- **JSONL** ✅ — one self-describing JSON object per line: append-only, crash-safe (a torn last line is skipped), streamable, parsed reliably by tooling (`jq`) and LLMs. An `iso` field keeps each record human-skimmable.

## Two sinks

1. **File:** `user://logs/breaker_<unix>.jsonl` (one per session), flushed after every write. The on-disk record for desktop / headless runs (`OS.get_user_data_dir()`); on web it lives in the browser's virtual FS.
2. **Echo:** every line also `print()`ed — the only LLM-reachable channel in a **web** export (surfaces in the browser console / Claude's preview console-log tool) and on **headless** stdout.

## API

- `_init(build_number: int, echo := true)` — opens the session file, writes `session_start` (carries the globalized `log_path`).
- `log_event(event: String, fields := {})` — writes one record. Envelope keys: `seq` (monotonic), `iso`, `ms` (`Time.get_ticks_msec`), `session`, `build`, `event`; then merged `fields`. **Note:** `JSON.stringify` emits keys alphabetically, so on-disk key order is sorted, not insertion order.
- `close()` — flush + close.

## Event types emitted by `main.gd`

`session_start`, `run_start` (round, `levels` snapshot, `resources`, derived `stats`), `smash` (round, `pos`, `targets`, `broke`), `upgrade` (key, level, cost, resources), `run_end` (breaks, earned, total, smashes, smashes_hit, targets_total), `open_balance`, `session_end`.

## Consumed by

`io/outputs.md` documents the file as a produced artifact. No save/restore — write-only telemetry.
