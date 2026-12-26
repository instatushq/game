## The astronaut coming out of a mole hole, cut off by the front of the hole like the moles are.
class_name MoleAstronaut extends Node2D

const PICTURE := preload("res://assets/astronaut/sprites/halting.png")
const PIXELS_PER_MOLE_PIXEL: float = 3.0
const HEIGHT: int = 42
const HEAD := Vector2(44.5, 19)
const SHADE := Color("8a9ad0")
## From, to and width of each strip, measured up from the front of the hole.
const STRIPS := [
	[-HEIGHT, -12, 48, Color.WHITE],
	[-12, -9, 39, Color.WHITE],
	[-9, -6, 39, SHADE],
	[-6, -3, 33, SHADE],
	[-3, 0, 21, SHADE],
]

var risen: float = 0.0:
	set(value):
		risen = value
		queue_redraw()

func _draw() -> void:
	var head_at := -roundi(HEIGHT * risen)
	for strip in STRIPS:
		var from := maxi(strip[0], head_at)
		var area := Vector2(strip[2], strip[1] - from)
		if area.y <= 0:
			continue
		var left: float = -area.x / 2.0
		draw_texture_rect_region(PICTURE, Rect2(Vector2(left, from), area), Rect2(HEAD + Vector2(left, from - head_at), area), strip[3])
