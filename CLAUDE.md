# CLAUDE.md — Agent Entry Point

This is the canonical entry point for any LLM agent working in this repo. Read it first, then follow the entry-point chain in Rule 4.

**Project:** BreakerClone — an incremental "breaker" game built in Godot. See [PROJECT-PITCH.md](PROJECT-PITCH.md) for the design narrative and [README.md](README.md) for the human overview.

---

## Rule set

These rules are load-bearing. Order matters — Rule 1 first because it is the one that gets violated.

### Rule 1 — No inline interpreter calls (but shell one-liners are fine)

Hard rule for **interpreters**: no `python -c`, `python3 -c`, `py -c`, `node -e`, etc.

Trigger: if `import` (or `require`, `using`, `#include`) appears in a command line you are about to send to a shell, **stop**. Create `scrap_scripts/<lang>/<NN>_<slug>.<ext>` and run that file.

Shell is different. Short one-liners in bash / PowerShell / cmd are allowed (`git status`, a single `grep`, `ls | head`). Escalate to a file the moment the one-liner grows loops, variables, conditionals, or more than a couple of pipes — then it goes in `scrap_scripts/<lang>/`.

Every script — scrap or util — must anchor to the repo root so it runs from any CWD: `Path(__file__).resolve().parents[N]` (Python) or the language equivalent. Never assume the invocation directory.

Promotion: the moment a scrap file is depended on by anything other than (a) a human at the CLI or (b) an LLM agent — i.e. it produces a build artifact, regenerates tracked content, or gets run often enough to justify a stable name — move it to `utils/<lang>/<descriptive_name>.<ext>`, drop the `NN_` prefix, give it a human name and a header comment, **and add a row to `utils/README.md`**.

Pass this rule, **verbatim and with a stern warning**, into every subagent prompt. Sonnet-tier models have ignored it before.

### Rule 2 — Production hierarchy

| Tier | Where | Pattern | Purpose |
|------|-------|---------|---------|
| Plan | `plans/` | `PLAN-<slug>.md`, indexed by `PLAN.md` | Forward-looking. Chat dump. |
| Design | `PROJECT-PITCH.md` | single narrative + decisions table | Why it is built this way. |
| Code-doc | `CodeDocs/` | mirrors `src/` with `.md`, indexed by `CODE-DESIGN.md` | Signatures + line numbers. Read **before** the matching code. |
| Src | `src/` | code | Reality. |

`PLAN.md` is an *index only* — one line per slug.

### Rule 3 — Sync discipline

Touching one tier means updating the matching files in the others.

- Change `src/` → update the matching `CodeDocs/sources/...` overview (signatures, line numbers, status, who-uses-it), tick off matching items in the `PLAN-<slug>.md`. If you changed a generated/consumed file format, update `CodeDocs/io/inputs.md` or `outputs.md`.
- Change `PROJECT-PITCH.md` → if a decision conflicts with existing `src/`, flag it in `DEV-LOG.md`.
- Change `PLAN-<slug>.md` → update root `PLAN.md` if the change adds or completes a top-level item.

**Read before navigating code.** Before opening any source file, read `CODE-DESIGN.md` and `CodeDocs/00_PROJECT.md` — they tell you whether an overview already answers your question without opening the source.

**On noticed desync, full audit.** If you read an overview and it's wrong (claims a method that doesn't exist, or misses a public member that does), don't just patch that one line — sweep the whole `CodeDocs/sources/` and `CodeDocs/io/` against current code and re-sync everything that drifted.

If you find an unexpected desync: flag it to the user, say docs need a resync, and re-raise it at the start of every subsequent phase until handled. Force a sync check before any `git push`.

### Rule 4 — Entry-point convention

- LLM: `CLAUDE.md` → `PLAN.md` / `PROJECT-PITCH.md` → per-slug → `CODE-DESIGN.md` → `CodeDocs/` → `src/`.
- Human: `README.md` → same downstream chain.

### Rule 5 — DEV-LOG vs git commits

Git commits = *what changed*. `DEV-LOG.md` = *why we chose this, what we tried first, what would surprise the next person*. Append-only, newest on top, absolute dates. **Write an entry before every commit** — minimum one line; a short paragraph for any non-obvious change.

### Rule 6 — Public-surface gate

Anything copied into a published bundle (a `build-public/` folder, a Pages deploy, a released artifact, an itch.io/Steam build) becomes publicly redistributed content. Before pushing changes that touch a public surface, run a content review:

- **Third-party material** (game assets, decompiled code, scraped text, copyrighted prose): only small, transformative excerpts. No verbatim bulk. For redistributed creative work, walk the four fair-use factors and note which you weighed if it isn't obvious.
- **Identity / private data:** no dead names, real last names, private absolute paths, secrets, or local-only material (Rule 7) in anything that reaches a public surface.

### Rule 7 — Identity & naming rules live in CLAUDE.local.md, never committed

Identity rules that gate public output go in the **gitignored** `CLAUDE.local.md`, not this committed file. See that file for the active rules on this machine.

### Rule 8 — Build number discipline

There is a single on-screen build number: `BUILD_NUMBER` in [`src/scripts/main.gd`](src/scripts/main.gd), rendered bottom-right on every screen.

- **Bump it by 1 on every change** that alters the game (code, tuning, assets) — before you finish the change, not after.
- **Report the new build number in chat** when you hand the change back ("Build N — <one-line of what changed>").
- It's the canonical "what am I looking at" marker, so a fresh export should always show the latest number. Re-export (`utils/powershell/export_web.ps1`) when you want the web build to reflect it.

---

## Where to look first

- [PLAN.md](PLAN.md) — index of active/completed plan slugs.
- [PROJECT-PITCH.md](PROJECT-PITCH.md) — design narrative + decisions table.
- [DEV-LOG.md](DEV-LOG.md) — why-we-did-it log, newest on top.
- [CODE-DESIGN.md](CODE-DESIGN.md) — index into `CodeDocs/` (read before `src/`).
- [README.md](README.md) — human entry point.
- `CLAUDE.local.md` — machine-specific paths, shell quirks, identity rules (gitignored).
