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

## 2026-06-17 — Three-screen run cycle + tuning + pop-ups; instant resources

**Context:** User reshaped the loop. Changes: (1) three screens — PLAY → RUN SUMMARY → UPGRADE — replacing the always-on upgrade panel; you Start Run from the upgrade screen. (2) Tuning: a node takes 4 hits; a fresh run starts with "time for 5 hits" (`round_length = run_hits() * BASE_COOLDOWN`, `run_hits` starts at 5, +2 per Round Time level). (3) Floating `+N` pop-up numbers on break. (4) Resources bank instantly on break — removed the fly-to-scoreboard ripple.

**Implementation:** `main.gd` now a `State { PLAY, SUMMARY, UPGRADE }` machine (`_set_state` toggles the time label, summary panel, upgrade panel, and pauses/hides the paddle off-PLAY). Added `popup_number.gd` (`PopupNumber`, parallel tween up+fade, `ThemeDB.fallback_font`). Deleted `score_bit.gd` (+ uid + overview). Upgrade screen is a 2-col `GridContainer` of the six buttons + Start Run; summary panel shows round/breaks/earned/total.

**Verified (in-browser via preview):** all three screens render; PLAY→SUMMARY (timer), SUMMARY→UPGRADE (Continue), UPGRADE→PLAY (Start Run) transitions work; round counter advances; the ~5s run length confirms the 5-hit tuning. Pop-up + instant-bank verified at code/headless level (clean run; checked the `draw_string` signature) — couldn't reliably stage a 4-hit break through synthetic canvas input in a 5s window, but the path is simple and will show on real play.

## 2026-06-17 — Web build verified in-browser; serve_web.py hardened

**Context:** Installed the non-mono `4.6.1.stable` web templates → `export_web.ps1` produced `build/web/` (index.html + wasm + pck + js). Launched the `breaker-web` preview and confirmed the game boots and runs embedded in the browser: HUD (Resources/Time/Round), four node circles, the cooldown-fill paddle, the six-upgrade panel, and the round timer cycling live.

**Bug hit + fix:** the preview-launched server would bind but then hang (curl `http=000`, wasm fetch timing out), while the same script run manually with stderr redirected to a file worked fine. Cause: the original single-threaded `HTTPServer` logged every request to stderr; the preview harness captures stderr through a pipe it doesn't fully drain, so the pipe buffer filled and the server blocked on `write` — classic pipe-fill deadlock. Rewrote `serve_web.py` to `ThreadingHTTPServer` with HTTP/1.1 keep-alive and **per-request logging off by default** (`SERVE_WEB_VERBOSE=1` to re-enable). Also had to kill orphaned server processes from earlier preview starts (`preview_stop` left a python child holding the port).

**Notes:** `build/` is gitignored, so the web artifact itself isn't tracked — rebuild with `export_web.ps1`. Preview gotcha: `py` spawns the interpreter with a ~1s bind delay, so probe readiness before asserting the server is down.

## 2026-06-17 — Non-mono build confirmed; export_web.ps1 ASCII fix

**Context:** Found a standard (non-mono) `Godot_std_console.exe` (`4.6.1.stable`) already installed next to the mono build. Set `$env:GODOT_STD` (User scope) to it and recorded both binaries in `CLAUDE.local.md`.

**Confirmed:** running the Web export with the non-mono build clears the C#/.NET error — the preset is accepted. The only remaining blocker is templates: Godot asks for `%APPDATA%\Godot\export_templates\4.6.1.stable\web_nothreads_{debug,release}.zip` (the no-threads variants, since the preset has thread support off). User is installing the non-mono `4.6.1-stable` templates.

**Fixed:** `export_web.ps1` failed to parse under Windows PowerShell 5.1 — the file is UTF-8 (no BOM), read as ANSI, and an em-dash (`—`) decoded to a byte PS treats as a smart-quote delimiter, breaking quote matching. Replaced with ASCII; keep these scripts pure-ASCII for 5.1. Also switched the doc examples from `pwsh` (absent here) to `powershell`.

## 2026-06-17 — Bare-loop game + web launch harness; mono build blocks web export

**Context:** Built the first playable (bare loop) and wired the preview to serve an embedded web build. Design grew three knobs from the user: paddle auto-fires on a cooldown (player only moves it), rate of fire is a sixth upgrade, and there's no physics-engine simulation — static nodes, tweened "score bits" flying to the counter. Paddle is rendered abstractly (DrawRect outline + a fill square growing 0→full as the cooldown charges).

**What landed:** `src/` Godot project (GL Compatibility renderer), scene built in code from a minimal `Main.tscn` root (`main.gd` + `paddle.gd`, `resource_node.gd`, `score_bit.gd`). Headless run (`--quit-after 30`) is clean — no parse/runtime errors. Plus the web harness: `src/export_presets.cfg` (Web, thread support off), `utils/python/serve_web.py` (COOP/COEP static server, repo-root anchored), and `.claude/launch.json` config `breaker-web`.

**Blocker found:** the installed Godot is `4.6.1.stable.mono` (.NET build). Godot 4 **refuses Web export from a mono editor build**, even for a GDScript-only project ("use a non-C# editor build to export"). So `build/web/` could not be produced. Resolution requires a standard (non-mono) Godot 4.6.1 + standard web export templates. Paused for the user's decision on downloading that build before committing the produced web artifact.

**Why GDScript (not C#):** chosen up front to keep web export simple; that decision is what makes switching to a standard editor build a clean, no-code-change fix.

**Notes / surprises:** No export templates were installed either (`%APPDATA%\Godot\export_templates` empty) — both the build flavor and the templates need resolving. `build/` is gitignored, so no web artifact is tracked regardless.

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
