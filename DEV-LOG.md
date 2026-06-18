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

## 2026-06-17 — No circle respawn (hard cap), upgrades as their own scene — build 4

**No respawn (Panda).** Circles used to refill the `max_circles()` cap over time during a run (`_process` spawner on `SPAWN_INTERVAL`). Removed entirely — the whole field now spawns once at `_start_run` and broken circles stay gone. So `max_circles()` is the hard ceiling on earnings per run, which is the entire reason the Circle Count upgrade exists. Updated `balance.html` to match: `supply = max_circles(L)` (dropped the spawn-over-time term). Confirmed in the sim — by round 25 with Count maxed (26 circles), breaks = 26 exactly; earnings = circles × value.

**Upgrades = their own scene.** New `src/scripts/upgrade_screen.gd` (`UpgradeScreen extends Control`), replacing the inline `_build_upgrade_panel` overlay. A node-graph of squares (faint connector lines) on its own `CanvasLayer`. Hovering a square shows an exact tooltip — `"<name> (cur / max)"`, the effect text, a `cur → next` value line, and the cost as a `$ money / cost` ratio (green if affordable, red if not) — matching the reference screenshot Panda supplied (deps lines intentionally skipped for now). Click an affordable, non-maxed square to buy. It's a pure view: `main` owns the model and pushes a per-upgrade view-model via `refresh()`; the screen emits `buy_requested`/`start_requested`. Restructured `main`'s UI into three `CanvasLayer`s (HUD / upgrade / chrome) so the build number + Balance button stay clickable on top of every screen.

**Level caps.** Added `MAX_LEVELS` (damage 8, size 6, fire_rate 8, count 12, value 10, round_time 8), shown as "cur / max" and enforced in `_on_buy`. Balance sim stops buying a track at its cap.

**Gotcha (same as build 3).** `class_name UpgradeScreen` isn't enough for a headless run — used `const UpgradeScreenScript := preload(...)` + `var _upgrade_screen: UpgradeScreenScript` to match the rest of the codebase.

**Verified:** headless parse + run clean (exit 0). Wrote a throwaway `SceneTree` smoke test (deleted) to exercise the runtime-only `refresh()`/`_show_tip()` paths (the WASM canvas can't be DOM-clicked and the preview screenshot tool times out on it) — both the affordable and maxed tooltip paths, badges, money, and positioning all pass. Note: in a `SceneTree._initialize()` the node's `_ready` hasn't run yet, so the smoke test had to refresh from `_process` (after the tree starts) — the production flow is fine because `main` adds the screen during its own `_ready`. Web re-exported; game boots build 4, logger streams; `balance.html` shows the hard cap (round 1 still earns 1, late-run breaks pinned to circle count).

## 2026-06-17 — JSONL telemetry, balance-screen button, hit-overlap fix — build 3

**Logging (LLM-targeted).** New `src/scripts/game_log.gd` (`GameLog`, a `RefCounted`). Format weighed explicitly: plain text is unstructured (brittle to parse), YAML's append/streaming story is poor (multi-doc separators, indentation-sensitive recovery) — **JSONL wins**: one self-describing JSON object per line, append-only, crash-safe (torn last line skipped), `jq`/LLM-friendly, with an `iso` field for human skimming. Dual sink: a `user://logs/breaker_<unix>.jsonl` file (flushed per write) **and** a `print()` echo of every line — the echo is the only LLM-reachable channel in a web export (browser console / preview console-log tool) and on headless stdout. `main.gd` logs `session_start/run_start/smash/upgrade/run_end/open_balance/session_end`; per-run counters feed the `run_end` aggregate (breaks, earned, smashes, smashes_hit, targets_total) — exactly the data to analyze hit efficiency.

**Gotcha:** relied on `class_name GameLog` first → headless parse error ("Could not find type GameLog"), because the global class cache isn't regenerated in a headless run. The rest of the codebase uses `preload` constants, not `class_name`, for exactly this reason. Switched to `const GameLogScript := preload(...)` + `var _log: GameLogScript`. Also: Godot's `JSON.stringify` alphabetizes keys, so on-disk key order is sorted (fine for JSONL).

**Balance-screen button.** Always-visible "Balance >" button (top-right HUD). On web it `JavaScriptBridge.eval("window.open('balance.html')")`; on desktop/editor it `OS.shell_open`s the tracked `web_extras/balance.html`. The page already links back to the game.

**Hit-detection bug (Panda).** `_on_smashed` tested `area_rect.has_point(node.position)` — only the circle's *center*, so a disc clipping the paddle edge wasn't hit. Replaced with `_rect_circle_overlap` (closest-point-on-rect within `node.radius`). Updated `balance.html`'s throughput model to match: effective paddle area now grows the half-size by the node radius (Minkowski sum).

**Verified:** headless emits valid JSONL for every event path (`session_start/run_start/smash/run_end/session_end`) with unique seqs, exit 0; `run_end` shows `smashes:5` (confirms the build-2 epsilon lands all 5 hits). Web re-exported; game boots build 3 with the logger echoing JSONL to the browser console; `balance.html` loads clean with the updated model (round 1 still earns 1, first upgrade round 1).

## 2026-06-17 — Two play-feel bugs: last-hit cutoff + circles popping in — build 2

**Context:** Panda flagged two small bugs after build 1.

**Bug 1 — final smash didn't count.** Run timer was exactly `run_hits · BASE_COOLDOWN` (5.0s). The paddle fires when its charge reaches the cooldown (~5.0s for the 5th hit), but `main._process` checks the clock and calls `_end_run()` — which disables the paddle — on that same frame, *before* the paddle's `_process` fires. So the last of the "5 hits" was always cancelled. **Fix:** `RUN_TIME_EPSILON=0.1` added to `round_length()`, so the clock outlasts the final scheduled smash. 0.1s is a comfortable margin over a 60fps frame and far short of the next cooldown, so it can't sneak in an extra hit.

**Bug 2 — circles popped in one-by-one.** `_start_run()` cleared the field, then the `_process` spawner added one circle per `SPAWN_INTERVAL` (0.35s) — so a fresh run started near-empty and filled over ~1.4s. **Fix:** `_start_run()` now spawns up to `max_circles()` immediately; the timed spawner only refills after breaks.

**Verified:** headless run clean (exit 0); web re-exported. The epsilon doesn't move balance — the projection sim already computed `floor(5.1/1.0)=5` smashes, so game and `balance.html` now agree that all 5 hits land.

## 2026-06-17 — Economy fix (cost-only), build number, balance projection page — build 1

**Context:** Play feedback from Panda — "you can just barely get 1 credit and then you have to earn 8 to get a single upgrade." Math confirms: run 1 (all lvl 1) is `node_hp=4`, `damage=1`, `cooldown=1.0`, `run_hits=5` (~5s), 4 circles → ~1 node = ~1 resource, vs. first upgrade cost 8 → ~8 grindy runs per upgrade.

**False start (reverted):** first pass softened round 1 itself (`NODE_HITS` 4→2, `BASE_RUN_HITS` 5→9, bigger paddle/more circles/faster base fire, cost `4·1.5^n`). Panda corrected: **round 1 is the deliberate fixed anchor** (4 hits/node, time for 5 hits → ~1 point); you tune the *rest* of the curve from there, not the anchor. Reverted all base-stat changes.

**Choice:** The grind was the *cost*, not the anchor. Single change in `main.gd`: `upgrade_cost` base `8 → 1` → `round(1·1.6^n)` = 1, 2, 3, 4, 7, 10… Everything else (node hits, run length, per-level scaling) restored to original. Now round 1's ~1 resource buys the first upgrade immediately; from round 2 it compounds (verified in the projection sim: first buy on round 1, ~4 upgrades/round average).

**Build number:** added `BUILD_NUMBER` const in `main.gd`, rendered bottom-right on every screen (CanvasLayer label, 45% alpha). New **Rule 8** in `CLAUDE.md`: bump it every change and report it in chat. This is build **1**.

**Balance page:** `web_extras/balance.html` — a standalone, dependency-free page that mirrors the `main.gd` formulas in JS and simulates round-by-round play: player power (resources/run) and upgrades bought per round, as line/bar charts + a per-round table. Costs and stat scaling are exact mirrors; the fuzzy throughput part (nodes broken/run) is exposed as two tunable sliders (smash uptime, cluster aim factor) plus a buy-strategy selector (best-ROI / cheapest / round-robin). `export_web.ps1` now copies `web_extras/*` into `build/web/` after export so it's served as a second page (`/balance.html`) and survives re-exports.

**Verified:** headless `--quit-after` run clean (exit 0). Web re-exported with the non-mono build; balance page loads in the `breaker-web` preview with zero console errors — DOM check shows round 1 earns exactly 1, first upgrade bought round 1, all charts/table populated. (Preview screenshot tool times out on the WASM canvas — known harness flakiness, not a page error.)

**Notes / surprises:** Numbers still arithmetic-tuned, not playtested at length — the balance page exists precisely to iterate on that. Biggest unmodeled variable remains paddle catch-rate on randomly-spread nodes (the slider defaults: uptime 0.85, cluster 1.0).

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
