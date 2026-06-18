extends Node2D
## A floating pop-up number (combat text). Spawned at a break point; drifts up
## and fades, then frees itself. Pure tween, no physics.
## See ../../CodeDocs/sources/scripts/popup_number.md
class_name PopupNumber

var text: String = "+1"
var color: Color = Color(0.65, 1.0, 0.72)
var _alpha: float = 1.0
var _font_size: int = 22


func popup(pos: Vector2, label: String, col: Color, font_size: int = 22) -> void:
	position = pos
	text = label
	color = col
	_font_size = font_size
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "position", pos + Vector2(0, -44), 0.7) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_alpha", 0.0, 0.7).set_ease(Tween.EASE_IN)
	tw.finished.connect(queue_free)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var c := color
	c.a = _alpha
	# A faint dark backing for readability, then the number.
	draw_string(font, Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_CENTER, -1,
		_font_size, Color(0, 0, 0, _alpha * 0.5))
	draw_string(font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_CENTER, -1,
		_font_size, c)
