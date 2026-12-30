class_name ShipPicture extends Node2D

## The painted ship. Its screens and lamps switch on and off one after the other.

signal went_dark
signal lit_up

const PARTS: int = 6
const DARKENING: Array[int] = [5, 6, 5, 4, 5, 3, 2, 3, 1, 0]
const CALM_DARKENING: Array[int] = [5, 4, 3, 2, 1, 0]
const DARK_STEP: float = 0.14
const LIGHT_STEP: float = GameTrack.SHIP_BEAT / 2.0
const WAITING_PARTS: int = 1
const LAMP := Vector2(-0.6, -0.8)
const LAMP_COLOR := Color("7ad8ff")
const LAMP_SHADE := Color("7a78c8")
const RED_LAMP := Vector2(0.1, -1.0)
const RED_LAMP_COLOR := Color("ff8a78")
const RED_LAMP_SHADE := Color("3a3478")

@onready var paint: Sprite2D = $Paint

var lit: int = PARTS: set = _set_lit
var _changing: Tween

func go_dark() -> void:
	_change(CALM_DARKENING if Calm.is_on else DARKENING, DARK_STEP).finished.connect(went_dark.emit)

func light_up(step: float = LIGHT_STEP) -> void:
	_change(range(lit + 1, PARTS + 1), step).finished.connect(lit_up.emit)

func light_the_astronaut(material_of_astronaut: ShaderMaterial) -> void:
	var is_dark := lit == 0
	material_of_astronaut.set_shader_parameter("lamp", RED_LAMP if is_dark else LAMP)
	material_of_astronaut.set_shader_parameter("lamp_color", RED_LAMP_COLOR if is_dark else LAMP_COLOR)
	material_of_astronaut.set_shader_parameter("shade", RED_LAMP_SHADE if is_dark else LAMP_SHADE)

func _change(steps: Array, step: float) -> Tween:
	if _changing:
		_changing.kill()
	_changing = create_tween()
	for parts in steps:
		_changing.tween_interval(step)
		_changing.tween_callback(_set_lit.bind(parts))
	_changing.tween_interval(step)
	return _changing

func _set_lit(parts: int) -> void:
	lit = parts
	paint.material.set_shader_parameter("lit", float(parts))
