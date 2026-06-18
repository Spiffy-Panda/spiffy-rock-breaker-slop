extends Node2D
## A "resource bit" spawned when a node breaks. Pure tweened animation (no
## physics): it flies from the break point to the scoreboard, then reports its
## value and frees itself. See ../../CodeDocs/sources/scripts/score_bit.md
class_name ScoreBit

## Emitted on arrival at the scoreboard, carrying the resource value to bank.
signal arrived(value: int)

var value: int = 1
var color: Color = Color(0.55, 0.95, 1.0)


func launch(start: Vector2, target: Vector2, drop_value: int, col: Color) -> void:
	position = start
	value = drop_value
	color = col
	# Slight scatter so a burst doesn't fly as one blob.
	var mid := start.lerp(target, 0.5) + Vector2(randf_range(-60, 60), randf_range(-60, 60))
	var tw := create_tween()
	tw.tween_method(_arc.bind(start, mid, target), 0.0, 1.0, 0.55) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		arrived.emit(value)
		queue_free())


# Quadratic Bezier so bits curve toward the scoreboard.
func _arc(t: float, a: Vector2, b: Vector2, c: Vector2) -> void:
	var ab := a.lerp(b, t)
	var bc := b.lerp(c, t)
	position = ab.lerp(bc, t)
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 5.0, color)
	draw_circle(Vector2.ZERO, 5.0, Color(1, 1, 1, 0.4))
