# utils — durable tooling catalog

Promoted, depended-on scripts with stable names. This README is a **catalog**: every promoted script gets a row. Scripts live under `utils/<lang>/` (`utils/python/`, `utils/powershell/`, …).

A script earns a place here once it's depended on by something other than a human at the CLI or an LLM agent — i.e. it produces a build artifact, regenerates tracked content, or runs often enough to justify a stable name (Rule 1, promotion). On promotion: drop the `NN_` prefix, give it a human name and a header comment, anchor it to the repo root, and add its row below.

## Catalog

| Script | Language | What it does | Depended on by |
|--------|----------|--------------|----------------|
| [`python/serve_web.py`](python/serve_web.py) | Python 3 | Serves `build/web/` (the Godot HTML5 export) over HTTP with cross-origin-isolation headers; repo-root anchored. | `.claude/launch.json` config `breaker-web` (the preview launcher) |
| [`powershell/export_web.ps1`](powershell/export_web.ps1) | PowerShell | Headless Web export of `src/` → `build/web/`; then copies `web_extras/*` (e.g. `balance.html`) into `build/web/` so static extra pages are served too. Repo-root anchored. Needs a **non-mono** Godot 4.6.1 (`-Godot` or `$env:GODOT_STD`). | Manual / preview build step |
