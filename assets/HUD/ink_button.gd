class_name InkButton extends Button

## A button without a look of its own. Whoever owns it draws it on the pixel grid.

const STATES: Array[StringName] = [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus", &"disabled"]

var place: Rect2

func _init() -> void:
	for state in STATES:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func put(at: Rect2, unit: float) -> void:
	place = at
	position = at.position * unit
	size = at.size * unit

func is_lit() -> bool:
	return is_hovered() or has_focus()
