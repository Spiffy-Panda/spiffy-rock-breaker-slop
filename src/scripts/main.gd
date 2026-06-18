extends Node2D
## BreakerClone — bare-loop milestone controller.
##
## Builds the entire scene in code from a minimal Main.tscn root (just this
## script on a Node2D), so there is no hand-authored scene tree to drift out of
## sync. Owns the play area, the paddle, the circle spawner, the round timer,
## the economy, and the upgrade UI.
##
## Loop: circles spawn -> paddle auto-smashes everything in its square ->
## broken circles fly to the scoreboard as resources -> resources buy the six
## upgrades. See ../../PROJECT-PITCH.md and ../../plans/PLAN-bare-loop.md.
## Overview: ../../CodeDocs/sources/scripts/main.md

const ResourceNodeScript := preload("res://scripts/resource_node.gd")
const PaddleScript := preload("res://scripts/paddle.gd")
const ScoreBitScript := preload("res://scripts/score_bit.gd")

# ---- Layout -----------------------------------------------------------------
const PLAY_RECT := Rect2(24, 64, 776, 560)
const SCORE_TARGET := Vector2(120, 26)   # world pos under the resources label

# ---- Economy / upgrades -----------------------------------------------------
var resources: int = 0
var round_number: int = 1
var round_time_left: float = 0.0

# Upgrade levels (all start at 1). Order here is the panel order.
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
func smash_cooldown() -> float: return maxf(0.12, 1.0 - float(levels.fire_rate - 1) * 0.08)
func max_circles() -> int: return 4 + (levels.count - 1) * 2
func circle_value() -> int: return 1 + (levels.value - 1)
func node_hp() -> float: return 3.0
func round_length() -> float: return 20.0 + float(levels.round_time - 1) * 5.0

func upgrade_cost(key: String) -> int:
	return int(round(8.0 * pow(1.6, float(levels[key] - 1))))

# ---- Node refs (built in _ready) -------------------------------------------
var _paddle: Node2D
var _nodes_root: Node2D
var _fx_root: Node2D
var _res_label: Label
var _timer_label: Label
var _round_label: Label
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
	_start_round(1)


func _process(delta: float) -> void:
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

	# Round clock.
	round_time_left -= delta
	if round_time_left <= 0.0:
		_start_round(round_number + 1)
	_refresh_hud()


func _draw() -> void:
	# Play-area border.
	draw_rect(PLAY_RECT, Color(1, 1, 1, 0.12), false, 2.0)
	draw_rect(PLAY_RECT, Color(0.10, 0.12, 0.18, 0.6), true)


# ---- Rounds & spawning ------------------------------------------------------
func _start_round(n: int) -> void:
	round_number = n
	round_time_left = round_length()
	for c in _nodes_root.get_children():
		c.queue_free()
	queue_redraw()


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
	var bit := ScoreBitScript.new()
	_fx_root.add_child(bit)
	bit.arrived.connect(_on_bit_arrived)
	bit.launch(node.position, SCORE_TARGET, node.value, Color(0.55, 0.95, 1.0))
	node.queue_free()


func _on_bit_arrived(value: int) -> void:
	resources += value
	_refresh_hud()
	_refresh_buttons()


# ---- UI ---------------------------------------------------------------------
func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	_res_label = Label.new()
	_res_label.position = Vector2(24, 14)
	_res_label.add_theme_font_size_override("font_size", 22)
	layer.add_child(_res_label)

	_timer_label = Label.new()
	_timer_label.position = Vector2(340, 14)
	_timer_label.add_theme_font_size_override("font_size", 22)
	layer.add_child(_timer_label)

	_round_label = Label.new()
	_round_label.position = Vector2(600, 14)
	_round_label.add_theme_font_size_override("font_size", 22)
	layer.add_child(_round_label)

	# Upgrade panel on the right.
	var panel := PanelContainer.new()
	panel.position = Vector2(816, 64)
	panel.custom_minimum_size = Vector2(312, 560)
	layer.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "UPGRADES"
	title.add_theme_font_size_override("font_size", 20)
	vbox.add_child(title)

	for def in UPGRADE_DEFS:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(288, 56)
		btn.autowrap_mode = TextServer.AUTOWRAP_OFF
		btn.pressed.connect(_on_buy.bind(def.key))
		vbox.add_child(btn)
		_buttons[def.key] = btn

	_refresh_buttons()


func _on_buy(key: String) -> void:
	var cost := upgrade_cost(key)
	if resources >= cost:
		resources -= cost
		levels[key] += 1
		_refresh_hud()
		_refresh_buttons()


func _refresh_hud() -> void:
	_res_label.text = "Resources: %d" % resources
	_timer_label.text = "Time: %0.1f" % maxf(0.0, round_time_left)
	_round_label.text = "Round %d" % round_number


func _refresh_buttons() -> void:
	for def in UPGRADE_DEFS:
		var key: String = def.key
		var cost := upgrade_cost(key)
		var btn: Button = _buttons[key]
		btn.text = "%s   Lv.%d\nCost: %d" % [def.label, levels[key], cost]
		btn.disabled = resources < cost
