extends Node2D
## The paddle: an abstract auto-firing AoE smasher. The player only moves it
## (Main keeps position glued to the cursor). It charges a smash on a cooldown
## and fires automatically when full. Rendered as a DrawRect outline square plus
## a second filled square that grows from 0 -> full size as the cooldown charges
## — so the paddle *is* its own cooldown gauge.
## See ../../CodeDocs/sources/scripts/paddle.md
class_name Paddle

## Emitted when the smash fires. Carries the square AoE rect in global space.
signal smashed(area_rect: Rect2)

var half_size: float = 28.0       # half the square's side length
var cooldown: float = 1.0         # seconds to charge one smash
var _charge: float = 0.0          # 0 .. cooldown

const OUTLINE_COLOR := Color(1, 1, 1, 0.9)
const FILL_COLOR := Color(0.30, 0.90, 1.00, 0.45)
const FLASH_COLOR := Color(1, 1, 1, 0.85)
var _flash: float = 0.0           # brief white flash right after a smash


func _process(delta: float) -> void:
	_charge += delta
	if _charge >= cooldown:
		_charge = 0.0
		_flash = 0.12
		var rect := Rect2(global_position - Vector2(half_size, half_size),
			Vector2(half_size * 2.0, half_size * 2.0))
		smashed.emit(rect)
	if _flash > 0.0:
		_flash = max(0.0, _flash - delta)
	queue_redraw()


func _draw() -> void:
	var side: float = half_size * 2.0
	# Cooldown fill: a centered square growing 0 -> full as charge fills.
	var f: float = clampf(_charge / cooldown, 0.0, 1.0)
	var fs: float = side * f
	draw_rect(Rect2(-fs * 0.5, -fs * 0.5, fs, fs), FILL_COLOR, true)
	# Outline square.
	draw_rect(Rect2(-half_size, -half_size, side, side), OUTLINE_COLOR, false, 2.0)
	# Smash flash.
	if _flash > 0.0:
		draw_rect(Rect2(-half_size, -half_size, side, side),
			Color(FLASH_COLOR.r, FLASH_COLOR.g, FLASH_COLOR.b, _flash / 0.12 * 0.8), true)
