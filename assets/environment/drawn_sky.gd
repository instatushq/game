class_name DrawnSky extends Node2D

## The view outside, drawn on the same pixel grid as the mini games, where the screen is 373 pixels high.

const SCREEN_HEIGHT: float = 373.0

@export var place: Texture2D
@export var mote_color := Color("a9f5dc")
@export var mote_wind := Vector2(-3, 4)

var clock: float = 0.0

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	var to_screen := get_global_transform_with_canvas()
	var unit := get_viewport_rect().size.y / SCREEN_HEIGHT
	draw_set_transform_matrix(to_screen.affine_inverse() * Transform2D(0.0, Vector2.ONE * unit, 0.0, Vector2.ZERO))
	var view := get_viewport_rect().size / unit
	_paint(view)

func _paint(view: Vector2) -> void:
	Place.draw(self, view, [place])
	Place.draw_motes(self, view, clock, 0.0, mote_color, mote_wind)
