extends Camera2D

## The sky drifts with the mouse. The ship stays still, so its buttons do too.
@export var margin: Vector2 = Vector2(6, 4)
@export var smoothing_speed: float = 5.0

@onready var sky: Node2D = $"../Sky"

func _process(delta: float) -> void:
	var from_middle := get_viewport().get_mouse_position() / get_viewport_rect().size * 2.0 - Vector2.ONE
	var goal := -from_middle.clamp(-Vector2.ONE, Vector2.ONE) * margin
	sky.position = sky.position.lerp(goal, minf(1.0, delta * smoothing_speed))
