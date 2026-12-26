class_name DrawnSky extends Node2D

## The view outside, drawn on the same pixel grid as the mini games, where the screen is 373 pixels high.

const SCREEN_HEIGHT: float = 373.0
const STAR_COUNT: int = 46
const STAR_COLORS: Array[Color] = [Color("394c62"), Color("626d83"), Color("0a4ca0"), Color("2684ce")]
const LINE := Color("394c62")
const MARK := Color("a4c2cd")
const DASH: float = 4.0
const DUST := preload("res://assets/environment/space_dust.png")
const DUST_SPEED: float = 0.4

@export var picture: Texture2D
@export var picture_place := Vector2(655, 190)
@export var paths := Vector3.ZERO
@export var path_marks := Vector2.ZERO
@export var star_speed: float = 9.0
@export var camera_follow: float = 0.12

var clock: float = 0.0

func _ready() -> void:
	if paths != Vector3.ZERO:
		picture = draw_paths(paths, path_marks)

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	var to_screen := get_global_transform_with_canvas()
	var unit := get_viewport_rect().size.y / SCREEN_HEIGHT
	draw_set_transform_matrix(to_screen.affine_inverse() * Transform2D(0.0, Vector2.ONE * unit, 0.0, Vector2.ZERO))
	var view := get_viewport_rect().size / unit
	var drift := (to_screen.origin / unit * camera_follow).round()
	draw_rect(Rect2(Vector2.ZERO, view), Color.BLACK)
	var stars_drift := drift + Vector2(0, clock * star_speed)
	draw_dust(self, view, stars_drift * DUST_SPEED)
	draw_stars(self, view, stars_drift)
	draw_texture(picture, picture_place + drift - picture.get_size() / 2.0)

static func draw_dust(canvas: CanvasItem, view: Vector2, drift: Vector2) -> void:
	var tile := DUST.get_size()
	var first := drift.floor().posmodv(tile) - tile
	for x in range(int(first.x), int(view.x), int(tile.x)):
		for y in range(int(first.y), int(view.y), int(tile.y)):
			canvas.draw_texture(DUST, Vector2(x, y))

static func draw_stars(canvas: CanvasItem, view: Vector2, drift: Vector2) -> void:
	for i in STAR_COUNT:
		draw_star(canvas, i, Vector2(fposmod(i * 137.5 + drift.x, view.x), fposmod(i * 91.7 + i * i * 3.1 + drift.y, view.y)))

static func draw_star(canvas: CanvasItem, index: int, at: Vector2) -> void:
	var place := at.floor()
	var color := STAR_COLORS[index % STAR_COLORS.size()]
	canvas.draw_rect(Rect2(place, Vector2.ONE), color)
	if index % 13 == 0:
		canvas.draw_rect(Rect2(place - Vector2(1, 0), Vector2(3, 1)), color)
		canvas.draw_rect(Rect2(place - Vector2(0, 1), Vector2(1, 3)), color)

## Three round flight paths. The middle one is dashed; the others carry a small mark at the given angle.
static func draw_paths(radii: Vector3, marks: Vector2) -> Texture2D:
	var half := int(maxf(radii.x, radii.z)) + 4
	var image := Image.create_empty(half * 2, half * 2, false, Image.FORMAT_RGBA8)
	for i in 3:
		draw_path(image, radii[i], i == 1)
	for mark in [Vector2.from_angle(marks.x) * radii.x, Vector2.from_angle(marks.y) * radii.z]:
		var corner := Vector2i(mark.round()) + Vector2i(half - 2, half - 2)
		image.fill_rect(Rect2i(corner, Vector2i(5, 5)), MARK)
		image.fill_rect(Rect2i(corner + Vector2i.ONE, Vector2i(3, 3)), Color.BLACK)
	return ImageTexture.create_from_image(image)

static func draw_path(image: Image, radius: float, is_dashed: bool) -> void:
	var middle := image.get_size() / 2
	var steps := int(radius * TAU * 1.5)
	for step in steps:
		var angle := step * TAU / steps
		if is_dashed and int(angle * radius / DASH) % 2 == 0:
			continue
		image.set_pixelv(Vector2i((Vector2.from_angle(angle) * radius).floor()) + middle, LINE)
