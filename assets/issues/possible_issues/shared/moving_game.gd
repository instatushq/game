## A mini game steered with the mouse or the movement keys.
class_name MovingGame extends MiniGame

const GEMS := [
	preload("res://assets/debris/fuel rocks/textures/fuel gem.png"),
	preload("res://assets/debris/fuel rocks/textures/fuel gem2.png"),
	preload("res://assets/debris/fuel rocks/textures/fuel gem3.png"),
]
const NAVY := Color("0b1a45")
const EDGE := Color("36b5f5")
const RED := Color("ff4d4f")
const GOLD := Color("ffb547")

var uses_keys: bool = false
var keys: Vector2
var _pointer_was: Vector2 = Vector2.INF

func advance(delta: float) -> void:
	keys = Vector2(_key("move_right") - _key("move_left"), _key("move_down") - _key("move_up"))
	if keys != Vector2.ZERO:
		uses_keys = true
		begin()
	elif _pointer_was != Vector2.INF and pointer.distance_to(_pointer_was) > 1.5:
		uses_keys = false
	_pointer_was = pointer
	super(delta)

func _key(action: StringName) -> float:
	return 1.0 if Input.is_action_pressed(action) else 0.0

## Where the mouse is in the world, not on the screen.
func aim() -> Vector2:
	return pointer + Vector2(view_x, 0)

## Sits below the "Power waits" sign.
func low_hint(rows: Array) -> void:
	hint(Vector2(minf(186.0, size.x - HINT_WIDTH), 302), rows)

func gem(at: Vector2, seed_value: float) -> void:
	glow(at, 24, TEAL, 0.45)
	sprite(GEMS[int(seed_value * 10.0) % 3], Rect2(0, 0, 64, 64), at, sin(clock * 2.0 + seed_value * 9.0) * 0.25)

func take_gem(at: Vector2, power: int = 1) -> void:
	sparks(at, 12, [LIGHT_TEAL, TEAL, Color.WHITE], 34)
	sound("smash", 1.6, -8.0)
	reward(power, at)
