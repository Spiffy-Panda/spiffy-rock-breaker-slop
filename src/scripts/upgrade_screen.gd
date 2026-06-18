extends Control
## BreakerClone — the Upgrade screen as its OWN scene (not an overlay panel).
##
## A node-graph of upgrade squares with faint connector lines. Hover a square for
## an exact description: the name with its level cap "(cur / max)", the effect
## text, the current -> next stat value, and the cost as a "$ money / cost" ratio
## (green when affordable). Click an affordable, non-maxed square to buy. A
## Start Run button (bottom-right) advances to the next run.
##
## This is a pure VIEW: main.gd owns the economy model and pushes a per-upgrade
## view-model in via refresh(); the screen only emits buy_requested /
## start_requested. See ../../CodeDocs/sources/scripts/upgrade_screen.md
class_name UpgradeScreen

signal buy_requested(key: String)
signal start_requested()

const SQUARE := 96.0
const GAP := 56.0

const C_AFFORD := Color(0.45, 0.85, 1.0)   # can buy
const C_LOCKED := Color(0.70, 0.25, 0.25)  # can't afford
const C_MAXED := Color(0.45, 0.90, 0.50)   # at level cap
const C_HOVER := Color(1.00, 0.85, 0.20)   # hovered
const C_BG := Color(0.10, 0.12, 0.17, 1.0)

var _squares := {}     # key -> Panel
var _badge := {}       # key -> Label (level / MAX)
var _items := {}       # key -> last view dict
var _centers := []     # Array[Vector2], square centers for connector lines
var _hover := ""
var _resources := 0

var _header: Label
var _sub: Label
var _money: Label
var _tip: PanelContainer
var _tip_title: Label
var _tip_desc: Label
var _tip_delta: Label
var _tip_cost: Label


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(
		ProjectSettings.get_setting("display/window/size/viewport_width", 1152),
		ProjectSettings.get_setting("display/window/size/viewport_height", 648))
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_header = _label(Vector2(28, 22), 26)
	_header.text = "UPGRADES"
	_sub = _label(Vector2(28, 60), 18)
	_sub.modulate = Color(0.70, 0.78, 0.90)

	_money = _label(Vector2(size.x - 330, 20), 26)
	_money.modulate = Color(1.0, 0.85, 0.30)

	var start := Button.new()
	start.text = "Start Run  >"
	start.add_theme_font_size_override("font_size", 22)
	start.size = Vector2(180, 56)
	start.position = Vector2(size.x - 200, size.y - 76)
	start.pressed.connect(func() -> void: start_requested.emit())
	add_child(start)

	_build_tooltip()


## Build the squares once from the upgrade defs (key, label, abbrev).
func build(defs: Array) -> void:
	var n := defs.size()
	var total := n * SQUARE + (n - 1) * GAP
	var x0 := (size.x - total) * 0.5
	var y := size.y * 0.5 - SQUARE * 0.5
	for i in n:
		var def: Dictionary = defs[i]
		var key: String = def.key
		var p := Panel.new()
		p.position = Vector2(x0 + i * (SQUARE + GAP), y)
		p.size = Vector2(SQUARE, SQUARE)
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		_apply_border(p, C_LOCKED)
		add_child(p)
		_squares[key] = p
		_centers.append(p.position + Vector2(SQUARE, SQUARE) * 0.5)

		var ab := Label.new()
		ab.text = def.abbrev
		ab.add_theme_font_size_override("font_size", 18)
		ab.size = Vector2(SQUARE, SQUARE)
		ab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(ab)

		var bd := Label.new()
		bd.add_theme_font_size_override("font_size", 14)
		bd.position = Vector2(6, SQUARE - 24)
		bd.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(bd)
		_badge[key] = bd

		p.mouse_entered.connect(_on_hover.bind(key))
		p.mouse_exited.connect(_on_unhover.bind(key))
		p.gui_input.connect(_on_square_input.bind(key))
	queue_redraw()


## Update money, badges, and per-square colors from the model's view-model.
func refresh(items_list: Array, resources: int, round_number: int) -> void:
	_resources = resources
	_money.text = "$ %d" % resources
	_sub.text = "Next run: Round %d" % (round_number + 1)
	for it in items_list:
		_items[it.key] = it
		_badge[it.key].text = "MAX" if it.maxed else "Lv %d" % it.level
		_recolor(it.key)
	if _hover != "":
		_show_tip(_hover)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.05, 1.0), true)
	for i in range(_centers.size() - 1):
		draw_line(_centers[i], _centers[i + 1], Color(1, 1, 1, 0.12), 2.0)


# ---- Interaction ------------------------------------------------------------
func _on_hover(key: String) -> void:
	_hover = key
	_recolor(key)
	_show_tip(key)


func _on_unhover(key: String) -> void:
	if _hover == key:
		_hover = ""
		_recolor(key)
		_tip.visible = false


func _on_square_input(event: InputEvent, key: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var it: Dictionary = _items.get(key, {})
		if it and it.affordable and not it.maxed:
			buy_requested.emit(key)


func _recolor(key: String) -> void:
	var col := C_LOCKED
	var it: Dictionary = _items.get(key, {})
	if it:
		if it.maxed: col = C_MAXED
		elif it.affordable: col = C_AFFORD
		else: col = C_LOCKED
	if _hover == key:
		col = C_HOVER
	_apply_border(_squares[key], col)


# ---- Tooltip ----------------------------------------------------------------
func _build_tooltip() -> void:
	_tip = PanelContainer.new()
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.13, 0.97)
	sb.set_border_width_all(2)
	sb.border_color = Color(1, 1, 1, 0.25)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(14)
	_tip.add_theme_stylebox_override("panel", sb)
	add_child(_tip)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.add_child(v)

	_tip_title = _tlabel(v, 20)
	var sep := HSeparator.new()
	v.add_child(sep)
	_tip_desc = _tlabel(v, 16)
	_tip_desc.modulate = Color(0.82, 0.86, 0.95)
	_tip_delta = _tlabel(v, 18)
	_tip_cost = _tlabel(v, 18)


func _show_tip(key: String) -> void:
	var it: Dictionary = _items.get(key, {})
	if it.is_empty():
		return
	_tip_title.text = "%s  (%d / %d)" % [it.label, it.level, it.max]
	_tip_desc.text = it.desc
	if it.maxed:
		_tip_delta.text = "MAX LEVEL"
		_tip_cost.text = ""
	else:
		_tip_delta.text = "%s   ->   %s" % [it.cur_str, it.next_str]
		_tip_cost.text = "$ %d / %d" % [_resources, it.cost]
		_tip_cost.modulate = Color(0.6, 1.0, 0.7) if it.affordable else Color(1.0, 0.6, 0.6)
	_tip.visible = true

	var sq: Panel = _squares[key]
	var ts := _tip.get_combined_minimum_size()
	var px := clampf(sq.position.x + SQUARE * 0.5 - ts.x * 0.5, 8.0, size.x - ts.x - 8.0)
	var py := maxf(8.0, sq.position.y - ts.y - 14.0)
	_tip.position = Vector2(px, py)


# ---- Helpers ----------------------------------------------------------------
func _apply_border(p: Panel, border: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_BG
	sb.set_border_width_all(3)
	sb.border_color = border
	sb.set_corner_radius_all(8)
	p.add_theme_stylebox_override("panel", sb)


func _label(pos: Vector2, fs: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", fs)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _tlabel(parent: Node, fs: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", fs)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l
