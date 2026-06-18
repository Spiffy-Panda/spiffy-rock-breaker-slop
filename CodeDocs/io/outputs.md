# io/outputs — formats the game produces

Catalog of every format/artifact BreakerClone writes. Keep in sync with `src/` (Rule 3): if a produced format changes, update this file.

## Outputs

| Artifact | Where | Produced by | Notes |
|----------|-------|-------------|-------|
| Web build | `build/web/` (gitignored) | `utils/powershell/export_web.ps1` | Godot HTML5 export (`index.*`) + copied `web_extras/*`. A **public surface** — gate per Rule 6 before any deploy. |
| Balance projection page | `web_extras/balance.html` → served at `/balance.html` | hand-authored (tracked); copied into `build/web/` by `export_web.ps1` | Standalone HTML/JS that mirrors `main.gd`'s economy formulas and simulates power/upgrades-per-round. Second page on the site. |

| Event log (JSONL) | `user://logs/breaker_<unix>.jsonl` (desktop: `OS.get_user_data_dir()`; web: browser virtual FS) + `print()` echo to stdout/console | `src/scripts/game_log.gd` ([overview](../sources/scripts/game_log.md)) | One self-describing JSON object per line, append-only & crash-safe, LLM-targeted. Events: `session_start`, `run_start`, `smash`, `upgrade`, `run_end`, `open_balance`, `session_end`. Envelope keys: `seq, iso, ms, session, build, event`. Keys are alphabetized by `JSON.stringify`. |

Still no save file — no progress persistence defined yet (candidate as the game grows).
