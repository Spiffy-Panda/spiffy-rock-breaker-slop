# DEV-LOG

Append-only decision log. **Newest on top.** Absolute dates. This records *why* — what we chose, what we tried first, what would surprise the next person. Git commits record *what changed*; this records the reasoning. Write an entry before every commit.

---

## Entry template

```
## YYYY-MM-DD — <short title>

**Context:** what prompted this.
**Options considered:** the alternatives, briefly.
**Choice:** what we did.
**Why:** the deciding factor.
**Notes / surprises:** anything the next person should know.
```

---

## 2026-06-17 — Bootstrap scaffold

**Context:** New empty repo for BreakerClone, an incremental breaker game in Godot. Initialized per the repo-initialization proto skill (v0.2).

**Options considered:** Pure-prose deliverable scaffold vs. code-bearing scaffold. This is a game with a `src/` tree, so code-bearing.

**Choice:** Ran the code-bearing branch — `CodeDocs/` + `CODE-DESIGN.md` are live and mirror `src/`. Created `plans/`, `src/`, `CodeDocs/{io,sources}`, `utils/{powershell,python}`, `scrap_scripts/{powershell,python}`. Wrote `CLAUDE.md` (full rule set), `CLAUDE.local.md` (machine + identity rules, gitignored), `README.md`, `PLAN.md`, `PROJECT-PITCH.md`, `CODE-DESIGN.md`, the `CodeDocs` index/io stubs, and the `utils`/`scrap_scripts` READMEs.

**Why:** Gives agents a deterministic read-order (Rule 4) and sync discipline (Rule 3) before any code exists.

**Notes / surprises:**
- Git initialized at bootstrap because the user asked for a commit. `.gitignore` excludes `CLAUDE.local.md` and `scrap_scripts/` from the first commit.
- No code written yet (no `project.godot`) — that waits for the first real plan slug. `src/` and `plans/` carry `.gitkeep`.
- Godot is not on PATH; it's reachable via the `godot` MCP server. Editor path left blank in `CLAUDE.local.md` until confirmed.
- The proto-skill file lives in the parent dir (`GodotProj/`), outside this repo, so it is not tracked here by construction.
