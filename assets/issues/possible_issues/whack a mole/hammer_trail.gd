## The streak behind a landing hammer, drawn in the moles' own pixels.
class_name HammerTrail extends Node2D

const PIXEL: float = 14.4
const LIFE: float = 0.05
const COLORS: Array[Color] = [Color("36b5f5"), Color("2684ce"), Color("0a4ca0")]
const FIRST_ANGLE: float = -122.0
const LENGTH: float = 32.0
const STEP: float = 1.4
## Distance from the end of the handle, and how much shorter the streak is there.
const LINES: Array[Vector2] = [Vector2(484, 0), Vector2(440, 8), Vector2(380, 16)]

var _turn: float = 0.0

func show_at(place: Vector2, turn: float) -> void:
	global_position = place
	_turn = turn
	visible = true
	queue_redraw()
	await get_tree().create_timer(LIFE).timeout
	visible = false

func _draw() -> void:
	for line in LINES:
		_draw_line(line.x, line.y)

func _draw_line(distance: float, shorter: float) -> void:
	var drawn: Dictionary[Vector2, bool] = {}
	var steps := int((LENGTH - shorter * 1.5) / STEP)
	for i in steps:
		var along := (shorter + i * STEP) / LENGTH
		if along > 0.55 and i % 2 == 1:
			continue
		var angle := deg_to_rad(FIRST_ANGLE + _turn + shorter + i * STEP)
		var at := (Vector2.from_angle(angle) * distance / PIXEL).round() * PIXEL
		if drawn.has(at):
			continue
		drawn[at] = true
		draw_rect(Rect2(at, Vector2(PIXEL, PIXEL)), COLORS[mini(int(along * COLORS.size()), COLORS.size() - 1)])
