extends Node2D
## A breakable resource node. Static (no physics) — it sits, takes damage from
## the paddle's smash, and breaks at 0 HP. Drawn as a circle that reddens and
## shrinks as it loses HP. See ../../CodeDocs/sources/scripts/resource_node.md
class_name ResourceNode

var radius: float = 16.0
var max_hp: float = 3.0
var hp: float = 3.0
var value: int = 1

const FULL_COLOR := Color(0.40, 0.80, 1.00)
const HURT_COLOR := Color(1.00, 0.35, 0.35)


func setup(pos: Vector2, hp_amount: float, drop_value: int) -> void:
	position = pos
	max_hp = max(hp_amount, 0.001)
	hp = max_hp
	value = drop_value
	queue_redraw()


## Apply damage. Returns true if this hit broke the node.
func apply_damage(amount: float) -> bool:
	hp -= amount
	queue_redraw()
	return hp <= 0.0


func _draw() -> void:
	var t: float = clampf(hp / max_hp, 0.0, 1.0)
	var col: Color = HURT_COLOR.lerp(FULL_COLOR, t)
	var r: float = radius * (0.6 + 0.4 * t)
	draw_circle(Vector2.ZERO, r, col)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(1, 1, 1, 0.55), 1.5, true)
