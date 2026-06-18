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

# ---- Layout -----------------------------------------------------------------
const PLAY_RECT := Rect2(24, 64, 1104, 560)

# ---- Tuning -----------------------------------------------------------------
const BASE_COOLDOWN := 1.0            # seconds per smash at base fire rate
const NODE_HITS := 4                  # a base node takes 4 base-damage hits
const BASE_RUN_HITS := 5              # a fresh run lasts "time for 5 hits"
const HITS_PER_ROUND_TIME_LVL := 2    # each Round Time level adds this many hits

# ---- State ------------------------------------------------------------------
enum State { PLAY, SUMMARY, UPGRADE }
var state: int = State.PLAY

var resources: int = 0
var round_number: int = 1
var round_time_left: float = 0.0

# Per-run stats (reset each run).
var run_breaks: int = 0
var run_earned: int = 0

# ---- Upgrades ---------------------------------------------------------------
const UPGRADE_DEFS := [
	{"key": "damage", "label": "Paddle Damage"},
	{"key": "size", "label": "Paddle Size"},
	{"key": "fire_rate", "label": "Rate of Fire"},
	{"key": "count", "label": "Circle Count"},
	{"key": "value", "label": "Circle Value"},
	{"key": "round_time", "label": "Round Time"},
]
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
func round_length() -> float: return float(run_hits()) * BASE_COOLDOWN

func upgrade_cost(key: String) -> int:
	return int(round(8.0 * pow(1.6, float(levels[key] - 1))))

# ---- Node refs (built in _ready) -------------------------------------------
var _paddle: Node2D
var _nodes_root: Node2D
var _fx_root: Node2D
var _res_label: Label
var _time_label: Label
var _round_label: Label
var _summary_panel: Control
var _summary_label: Label
var _upgrade_panel: Control
var _upgrade_res_label: Label
var _buttons := {}        # key -> Button
var _spawn_accum: float = 0.0
const SPAWN_INTERVAL := 0.35


func _ready() -> void:
	_nodes_root = Node2D.new()
	add_child(_nodes_root)
	_fx_root = Node2D.new()
	add_child(_fx_root)

	_paddle = PaddleScript.new()
	add_child(_paddle)
	_paddle.smashed.connect(_on_smashed)

	_build_ui()
	_start_run(1)


func _process(delta: float) -> void:
	if state == State.PLAY:
		# Paddle follows the cursor, clamped to the play area.
		var m := get_global_mouse_position()
		_paddle.global_position = Vector2(
			clampf(m.x, PLAY_RECT.position.x, PLAY_RECT.end.x),
			clampf(m.y, PLAY_RECT.position.y, PLAY_RECT.end.y))
		_paddle.half_size = paddle_half()
		_paddle.cooldown = smash_cooldown()

		# Spawn up to the cap over time.
		_spawn_accum += delta
		if _spawn_accum >= SPAWN_INTERVAL:
			_spawn_accum = 0.0
			if _nodes_root.get_child_count() < max_circles():
				_spawn_circle()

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
	_time_label.visible = (s == State.PLAY)
	_summary_panel.visible = (s == State.SUMMARY)
	_upgrade_panel.visible = (s == State.UPGRADE)
	_paddle.visible = (s == State.PLAY)
	_paddle.set_process(s == State.PLAY)


func _start_run(n: int) -> void:
	round_number = n
	run_breaks = 0
	run_earned = 0
	round_time_left = round_length()
	_spawn_accum = 0.0
	for c in _nodes_root.get_children():
		c.queue_free()
	_set_state(State.PLAY)
	_refresh_hud()


func _end_run() -> void:
	for c in _nodes_root.get_children():
		c.queue_free()
	_summary_label.text = "Round %d\n\nNodes broken:  %d\nResources earned:  +%d\n\nTotal resources:  %d" % [
		round_number, run_breaks, run_earned, resources]
	_set_state(State.SUMMARY)


func _on_continue() -> void:
	_set_state(State.UPGRADE)
	_refresh_buttons()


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
	for node in _nodes_root.get_children():
		if area_rect.has_point(node.position):
			if node.apply_damage(dmg):
				_break_node(node)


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
	var layer := CanvasLayer.new()
	add_child(layer)

	_res_label = _make_label(layer, Vector2(24, 14), 22)
	_time_label = _make_label(layer, Vector2(430, 14), 22)
	_round_label = _make_label(layer, Vector2(720, 14), 22)

	_build_summary_panel(layer)
	_build_upgrade_panel(layer)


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


func _build_upgrade_panel(layer: CanvasLayer) -> void:
	_upgrade_panel = PanelContainer.new()
	_upgrade_panel.position = Vector2(176, 90)
	_upgrade_panel.custom_minimum_size = Vector2(800, 508)
	layer.add_child(_upgrade_panel)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	_upgrade_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "UPGRADES"
	title.add_theme_font_size_override("font_size", 28)
	vbox.add_child(title)

	_upgrade_res_label = Label.new()
	_upgrade_res_label.add_theme_font_size_override("font_size", 22)
	vbox.add_child(_upgrade_res_label)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	vbox.add_child(grid)

	for def in UPGRADE_DEFS:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(360, 60)
		btn.pressed.connect(_on_buy.bind(def.key))
		grid.add_child(btn)
		_buttons[def.key] = btn

	var start := Button.new()
	start.text = "Start Run  >"
	start.custom_minimum_size = Vector2(0, 56)
	start.add_theme_font_size_override("font_size", 22)
	start.pressed.connect(_on_start_run)
	vbox.add_child(start)


func _on_buy(key: String) -> void:
	var cost := upgrade_cost(key)
	if resources >= cost:
		resources -= cost
		levels[key] += 1
		_refresh_hud()
		_refresh_buttons()


func _refresh_hud() -> void:
	_res_label.text = "Resources: %d" % resources
	_time_label.text = "Time: %0.1f" % maxf(0.0, round_time_left)
	_round_label.text = "Round %d" % round_number


func _refresh_buttons() -> void:
	_upgrade_res_label.text = "Resources: %d" % resources
	for def in UPGRADE_DEFS:
		var key: String = def.key
		var cost := upgrade_cost(key)
		var btn: Button = _buttons[key]
		btn.text = "%s   Lv.%d\nCost: %d" % [def.label, levels[key], cost]
		btn.disabled = resources < cost
