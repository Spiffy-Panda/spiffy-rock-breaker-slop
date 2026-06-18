# CODE-DESIGN — index into CodeDocs/

This is the index into the code-documentation tier. **Read this and `CodeDocs/00_PROJECT.md` before opening any file in `src/`** — an overview here may answer your question without reading the source (Rule 4).

The `CodeDocs/` tree mirrors `src/`. Each source file gets an overview in `CodeDocs/sources/<path>.md` carrying its public signatures, line numbers, status, and who-uses-it. Keep these in sync with `src/` (Rule 3).

## Layout

- [`CodeDocs/00_PROJECT.md`](CodeDocs/00_PROJECT.md) — project-wide architecture overview.
- [`CodeDocs/io/inputs.md`](CodeDocs/io/inputs.md) — formats/resources the game consumes (save data, config, assets).
- [`CodeDocs/io/outputs.md`](CodeDocs/io/outputs.md) — formats the game produces (save files, exports).
- `CodeDocs/sources/` — per-file overviews mirroring `src/`.

## Source overview index

| Source file | Overview | Status |
|-------------|----------|--------|
| `src/Main.tscn` | (minimal root; scene built in code) | working |
| `src/scripts/main.gd` | [main.md](CodeDocs/sources/scripts/main.md) | working (3-screen loop) |
| `src/scripts/paddle.gd` | [paddle.md](CodeDocs/sources/scripts/paddle.md) | working |
| `src/scripts/resource_node.gd` | [resource_node.md](CodeDocs/sources/scripts/resource_node.md) | working |
| `src/scripts/popup_number.gd` | [popup_number.md](CodeDocs/sources/scripts/popup_number.md) | working |
| `src/scripts/game_log.gd` | [game_log.md](CodeDocs/sources/scripts/game_log.md) | working (JSONL, LLM-targeted) |
| `src/scripts/upgrade_screen.gd` | [upgrade_screen.md](CodeDocs/sources/scripts/upgrade_screen.md) | working (own scene, node-graph) |
