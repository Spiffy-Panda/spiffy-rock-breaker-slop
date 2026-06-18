extends Node2D
## BreakerClone — bare-loop milestone controller.
##
## Builds the entire scene in code from a minimal Main.tscn root (just this
## script on a Node2D), so there is no hand-authored scene tree to drift.
##
## Three-screen run cycle:
##   PLAY     — circles spawn, paddle auto-smashes everything in its square,
##              resources bank instantly on break (with a +N pop-up). Ends when
##              the run timer hits 0.
##   SUMMARY  — recap of the run just played; Continue -> UPGRADE.
##   UPGRADE  — spend resources on the six upgrades; Start Run -> next PLAY.
##
## See ../../PROJECT-PITCH.md and ../../plans/PLAN-bare-loop.md.
## Overview: ../../CodeDocs/sources/scripts/main.md

const ResourceNodeScript := preload("res://scripts/resource_node.gd")
const PaddleScript := preload("res://scripts/paddle.gd")
const PopupNumberScript := preload("res://scripts/popup_number.gd")
const GameLogScript := preload("res://scripts/game_log.gd")
const UpgradeScreenScript := preload("res://scripts/upgrade_screen.gd")

# ---- Layout -----------------------------------------------------------------
const PLAY_RECT := Rect2(24, 64, 1104, 560)

# ---- Tuning -----------------------------------------------------------------
const BASE_COOLDOWN := 1.0            # seconds per smash at base fire rate
const NODE_HITS := 4                  # a base node takes 4 base-damage hits
const BASE_RUN_HITS := 5              # a fresh run lasts "time for 5 hits"
const HITS_PER_ROUND_TIME_LVL := 2    # each Round Time level adds this many hits
const RUN_TIME_EPSILON := 0.1         # tiny pad so the final smash lands before the clock hits 0

# Build number — bump on EVERY change and report it in chat (see CLAUDE.md).
const BUILD_NUMBER := 4

# ---- State ------------------------------------------------------------------
enum State { PLAY, SUMMARY, UPGRADE }
var state: int = State.PLAY

var resources: int = 0
var round_number: int = 1
var round_time_left: float = 0.0

# Per-run stats (reset each run).
var run_breaks: int = 0
var run_earned: int = 0
var run_smashes: int = 0       # smashes fired this run
var run_smash_hits: int = 0    # smashes that overlapped at least one node
var run_targets: int = 0       # total node-overlaps across all smashes

# Event logger (JSONL, LLM-targeted). Built in _ready.
var _log: GameLogScript

# ---- Upgrades ---------------------------------------------------------------
const UPGRADE_DEFS := [
	{"key": "damage", "label": "Paddle Damage", "abbrev": "DMG", "desc": "Each smash deals more damage."},
	{"key": "size", "label": "Paddle Size", "abbrev": "SIZE", "desc": "The paddle covers a larger area."},
	{"key": "fire_rate", "label": "Rate of Fire", "abbrev": "FIRE", "desc": "The smash recharges faster."},
	{"key": "count", "label": "Circle Count", "abbrev": "CNT", "desc": "More circles at the start of each run.\nCircles do NOT respawn, so this caps your earnings per run."},
	{"key": "value", "label": "Circle Value", "abbrev": "VAL", "desc": "Each broken circle drops more resources."},
	{"key": "round_time", "label": "Round Time", "abbrev": "TIME", "desc": "More time (smashes) per run."},
]
const MAX_LEVELS := {
	"damage": 8, "size": 6, "fire_rate": 8,
	"count": 12, "value": 10, "round_time": 8,
}
var levels := {
	"damage": 1, "size": 1, "fire_rate": 1,
	"count": 1, "value": 1, "round_time": 1,
}

# ---- Derived stats ----------------------------------------------------------
func paddle_damage() -> float: return 1.0 + float(levels.damage - 1) * 1.0
func paddle_half() -> float: return 26.0 + float(levels.size - 1) * 6.0
func smash_cooldown() -> float: return maxf(0.12, BASE_COOLDOWN - float(levels.fire_rate - 1) * 0.08)
func max_circles() -> int: return 4 + (levels.count - 1) * 2
func circle_value() -> int: return 1 + (levels.value - 1)
func node_hp() -> float: return float(NODE_HITS)
func run_hits() -> int: return BASE_RUN_HITS + (levels.round_time - 1) * HITS_PER_ROUND_TIME_LVL
func round_length() -> float: return float(run_hits()) * BASE_COOLDOWN + RUN_TIME_EPSILON

# Round 1 is the fixed anchor (~1 resource earned). The grind fix is here: base
# cost 1 (was 8) so that first point buys your first upgrade, then it compounds.
func upgrade_cost(key: String) -> int:
	return int(round(1.0 * pow(1.6, float(levels[key] - 1))))

# ---- Node refs (built in _ready) -------------------------------------------
var _paddle: Node2D
var _nodes_root: Node2D
var _fx_root: Node2D
var _res_label: Label
var _time_label: Label
var _round_label: Label
var _summary_panel: Control
var _summary_label: Label
var _upgrade_screen: UpgradeScreenScript


func _ready() -> void:
	_log = GameLogScript.new(BUILD_NUMBER)

	_nodes_root = Node2D.new()
	add_child(_nodes_root)
	_fx_root = Node2D.new()
	add_child(_fx_root)

	_paddle = PaddleScript.new()
	add_child(_paddle)
	_paddle.smashed.connect(_on_smashed)

	_build_ui()
	_start_run(1)


func _exit_tree() -> void:
	if _log:
		_log.log_event("session_end", {})
		_log.close()


func _process(delta: float) -> void:
	if state == State.PLAY:
		# Paddle follows the cursor, clamped to the play area.
		var m := get_global_mouse_position()
		_paddle.global_position = Vector2(
			clampf(m.x, PLAY_RECT.position.x, PLAY_RECT.end.x),
			clampf(m.y, PLAY_RECT.position.y, PLAY_RECT.end.y))
		_paddle.half_size = paddle_half()
		_paddle.cooldown = smash_cooldown()

		# Run clock.
		round_time_left -= delta
		if round_time_left <= 0.0:
			_end_run()

	_refresh_hud()


func _draw() -> void:
	# Play-area border + backing.
	draw_rect(PLAY_RECT, Color(0.10, 0.12, 0.18, 0.6), true)
	draw_rect(PLAY_RECT, Color(1, 1, 1, 0.12), false, 2.0)


# ---- State transitions ------------------------------------------------------
func _set_state(s: int) -> void:
	state = s
	var playing := (s == State.PLAY)
	_res_label.visible = playing
	_time_label.visible = playing
	_round_label.visible = playing
	_summary_panel.visible = (s == State.SUMMARY)
	_upgrade_screen.visible = (s == State.UPGRADE)
	_paddle.visible = playing
	_paddle.set_process(playing)


func _start_run(n: int) -> void:
	round_number = n
	run_breaks = 0
	run_earned = 0
	run_smashes = 0
	run_smash_hits = 0
	run_targets = 0
	round_time_left = round_length()
	for c in _nodes_root.get_children():
		c.queue_free()
	# Spawn the run's whole field up front. Circles do NOT respawn — once broken
	# they're gone, so max_circles() is the hard cap on earnings per run (that's
	# the entire point of the Circle Count upgrade).
	for i in max_circles():
		_spawn_circle()
	_set_state(State.PLAY)
	_refresh_hud()
	_log.log_event("run_start", {
		"round": round_number,
		"levels": levels.duplicate(),
		"resources": resources,
		"stats": {
			"paddle_damage": paddle_damage(),
			"paddle_half": paddle_half(),
			"smash_cooldown": smash_cooldown(),
			"max_circles": max_circles(),
			"circle_value": circle_value(),
			"node_hp": node_hp(),
			"run_hits": run_hits(),
			"round_length": round_length(),
		},
	})


func _end_run() -> void:
	for c in _nodes_root.get_children():
		c.queue_free()
	_summary_label.text = "Round %d\n\nNodes broken:  %d\nResources earned:  +%d\n\nTotal resources:  %d" % [
		round_number, run_breaks, run_earned, resources]
	_log.log_event("run_end", {
		"round": round_number,
		"breaks": run_breaks,
		"earned": run_earned,
		"total_resources": resources,
		"smashes": run_smashes,
		"smashes_hit": run_smash_hits,
		"targets_total": run_targets,
	})
	_set_state(State.SUMMARY)


func _on_continue() -> void:
	_set_state(State.UPGRADE)
	_refresh_upgrade()


func _on_start_run() -> void:
	_start_run(round_number + 1)


# ---- Spawning & smashing ----------------------------------------------------
func _spawn_circle() -> void:
	var node := ResourceNodeScript.new()
	_nodes_root.add_child(node)
	var pad := 24.0
	var pos := Vector2(
		randf_range(PLAY_RECT.position.x + pad, PLAY_RECT.end.x - pad),
		randf_range(PLAY_RECT.position.y + pad, PLAY_RECT.end.y - pad))
	node.setup(pos, node_hp(), circle_value())


func _on_smashed(area_rect: Rect2) -> void:
	var dmg := paddle_damage()
	var targets := 0
	var broke := 0
	# Hit test is square-vs-circle OVERLAP (not just the circle's center point):
	# a node counts if any part of its disc intersects the paddle square.
	for node in _nodes_root.get_children():
		if _rect_circle_overlap(area_rect, node.position, node.radius):
			targets += 1
			if node.apply_damage(dmg):
				broke += 1
				_break_node(node)
	run_smashes += 1
	run_targets += targets
	if targets > 0:
		run_smash_hits += 1
	var ctr := area_rect.get_center()
	_log.log_event("smash", {
		"round": round_number,
		"pos": [roundi(ctr.x), roundi(ctr.y)],
		"targets": targets,
		"broke": broke,
	})


## True if the disc (center c, radius r) overlaps the axis-aligned rect at all.
func _rect_circle_overlap(rect: Rect2, c: Vector2, r: float) -> bool:
	var closest := Vector2(
		clampf(c.x, rect.position.x, rect.end.x),
		clampf(c.y, rect.position.y, rect.end.y))
	return closest.distance_squared_to(c) <= r * r


func _break_node(node: Node2D) -> void:
	# Resources bank instantly (no fly-to-score), with a pop-up number.
	resources += node.value
	run_earned += node.value
	run_breaks += 1
	var popup := PopupNumberScript.new()
	_fx_root.add_child(popup)
	popup.popup(node.position, "+%d" % node.value, Color(0.65, 1.0, 0.72))
	node.queue_free()
	_refresh_hud()


# ---- UI ---------------------------------------------------------------------
func _build_ui() -> void:
	# Play HUD (resources / time / round) — only shown during PLAY.
	var hud := CanvasLayer.new()
	hud.layer = 1
	add_child(hud)
	_res_label = _make_label(hud, Vector2(24, 14), 22)
	_time_label = _make_label(hud, Vector2(430, 14), 22)
	_round_label = _make_label(hud, Vector2(720, 14), 22)
	_build_summary_panel(hud)

	# Upgrade screen — its OWN full-screen scene on a higher layer.
	var upg := CanvasLayer.new()
	upg.layer = 2
	add_child(upg)
	_upgrade_screen = UpgradeScreenScript.new()
	upg.add_child(_upgrade_screen)
	_upgrade_screen.build(UPGRADE_DEFS)
	_upgrade_screen.buy_requested.connect(_on_buy)
	_upgrade_screen.start_requested.connect(_on_start_run)
	_upgrade_screen.visible = false

	# Chrome — always on top and clickable, over every screen.
	var chrome := CanvasLayer.new()
	chrome.layer = 3
	add_child(chrome)
	var build_label := _make_label(chrome, Vector2(1012, 626), 14)
	build_label.text = "build %d" % BUILD_NUMBER
	build_label.modulate = Color(1, 1, 1, 0.45)
	var balance_btn := Button.new()
	balance_btn.text = "Balance  >"
	balance_btn.position = Vector2(1000, 10)
	balance_btn.custom_minimum_size = Vector2(140, 34)
	balance_btn.pressed.connect(_on_open_balance)
	chrome.add_child(balance_btn)


## Open the balance projection page. On web it opens balance.html in a new tab;
## on desktop/editor it shell-opens the tracked source file.
func _on_open_balance() -> void:
	_log.log_event("open_balance", {"round": round_number, "state": state})
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.open('balance.html', '_blank')", true)
	else:
		OS.shell_open(ProjectSettings.globalize_path("res://../web_extras/balance.html"))


func _make_label(parent: Node, pos: Vector2, size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	parent.add_child(l)
	return l


func _build_summary_panel(layer: CanvasLayer) -> void:
	_summary_panel = PanelContainer.new()
	_summary_panel.position = Vector2(351, 170)
	_summary_panel.custom_minimum_size = Vector2(450, 320)
	layer.add_child(_summary_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	_summary_panel.add_child(vbox)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	vbox.add_child(margin)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 16)
	margin.add_child(inner)

	var title := Label.new()
	title.text = "RUN COMPLETE"
	title.add_theme_font_size_override("font_size", 28)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inner.add_child(title)

	_summary_label = Label.new()
	_summary_label.add_theme_font_size_override("font_size", 20)
	inner.add_child(_summary_label)

	var cont := Button.new()
	cont.text = "Continue  ->"
	cont.custom_minimum_size = Vector2(0, 48)
	cont.pressed.connect(_on_continue)
	inner.add_child(cont)


func _on_buy(key: String) -> void:
	if levels[key] >= MAX_LEVELS[key]:
		return
	var cost := upgrade_cost(key)
	if resources >= cost:
		resources -= cost
		levels[key] += 1
		_log.log_event("upgrade", {
			"round": round_number,
			"key": key,
			"level": levels[key],
			"cost": cost,
			"resources": resources,
		})
		_refresh_upgrade()


func _refresh_hud() -> void:
	_res_label.text = "Resources: %d" % resources
	_time_label.text = "Time: %0.1f" % maxf(0.0, round_time_left)
	_round_label.text = "Round %d" % round_number


## Push the current economy state into the upgrade screen as a view-model.
func _refresh_upgrade() -> void:
	var items := []
	for def in UPGRADE_DEFS:
		var key: String = def.key
		var lvl: int = levels[key]
		var maxl: int = MAX_LEVELS[key]
		var maxed := lvl >= maxl
		var cost := upgrade_cost(key)
		items.append({
			"key": key,
			"label": def.label,
			"desc": def.desc,
			"level": lvl,
			"max": maxl,
			"maxed": maxed,
			"cost": cost,
			"affordable": (not maxed and resources >= cost),
			"cur_str": _stat_str(key, lvl),
			"next_str": _stat_str(key, lvl + 1),
		})
	_upgrade_screen.refresh(items, resources, round_number)


## Human-readable value of an upgrade's stat at a hypothetical level (for the
## "current -> next" line in the tooltip). Mirrors the derived-stat formulas.
func _stat_str(key: String, level: int) -> String:
	match key:
		"damage": return "%d dmg" % int(1 + (level - 1))
		"size": return "%d px" % int(26 + (level - 1) * 6)
		"fire_rate": return "%.2fs" % maxf(0.12, BASE_COOLDOWN - float(level - 1) * 0.08)
		"count": return "%d circles" % (4 + (level - 1) * 2)
		"value": return "%d / circle" % (1 + (level - 1))
		"round_time": return "%d hits" % (BASE_RUN_HITS + (level - 1) * HITS_PER_ROUND_TIME_LVL)
	return ""
