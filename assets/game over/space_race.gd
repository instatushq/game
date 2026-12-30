class_name SpaceRace extends Node2D

## The leaderboard as a race around the moon: the top three fly rockets and you are the astronaut on the outer path.

const BOARD := Vector2(664, 373)
const LEAST_WIDTH: float = 511.0
const PIXELS_PER_UNIT: float = 3.75
const STAR_SPEED: float = 2.0
const LIST_AREA := Rect2(28, 20, 284, 353)
const DUST_FROM: float = 312.0
const DUST_FADE: float = 130.0

const MOON := preload("res://assets/internal ship/moon.png")
const MOON_PLACE := Vector2(588, 58)
const MOST_LEFT_MOON: float = 510.0
const PATHS: Array[float] = [164.0, 196.0, 228.0]
const YOUR_PATH: float = 262.0

const ROCKETS := preload("res://assets/game over/rockets.png")
const ROCKET_SIZE := Vector2(9, 10)
const ROCKET_ZOOM: float = 2.0
const ROCKET_ANGLES: Array[float] = [158.0, 126.0, 96.0]
const ROCKET_TURNS: Array[float] = [0.0, 0.0, -PI / 2.0]
const ROCKET_COLORS: Array[Color] = [Color("ffb547"), Color("f7f8f8"), Color("36b5f5")]
const ROCKET_EDGE: float = 42.0
const SWAY: float = 1.5
const LONGEST_NAME: int = 12

const TRAIL_LENGTH: float = 36.0
const TRAIL_STEP: float = 2.8
const TRAIL_SPEED: float = 3.0
const TRAIL_THIN_FROM: float = 17.0

const LANDING := Vector2(-46, 43)
const WINNER_NAME := Vector2(-87, 40)
const FLAG := Vector2(-67, 30)
const FLAG_POLE: float = 22.0
const GROUND: float = 53.0
const GROUND_LINE := Vector2(-54, 17)
const GROUND_DOTS: Array[float] = [-71.0, -62.0, -57.0, -35.0, -30.0]
const GROUND_COLOR := Color("394c62")
const GROUND_DOT_COLOR := Color("626d83")

const ASTRONAUT := preload("res://assets/astronaut/sprites/halting.png")
const ASTRONAUT_PART := Rect2(0, 0, 118, 91)
const ASTRONAUT_ZOOM: float = 0.5
const YOUR_ANGLE: float = 124.0

@export var has_new_score: bool = false

@onready var leaderboard: Control = $Leaderboard

var leaders: Array[String] = []
var is_finished: bool = false
var your_place: String = ""
var clock: float = 0.0
var paths: Texture2D
var unit: float
var view: Vector2
var start: Vector2
var moon: Vector2

func _ready() -> void:
	var half := int(YOUR_PATH) + 4
	var image := Image.create_empty(half * 2, half * 2, false, Image.FORMAT_RGBA8)
	for radius in PATHS:
		DrawnSky.draw_path(image, radius, false)
	DrawnSky.draw_path(image, YOUR_PATH, true)
	paths = ImageTexture.create_from_image(image)
	_fit_screen()

func _process(delta: float) -> void:
	clock += delta
	_fit_screen()
	queue_redraw()

func show_leaders(entries: Array, finished: bool) -> void:
	is_finished = finished
	leaders.assign(entries.slice(0, PATHS.size()).map(func(entry): return str(entry.name).left(LONGEST_NAME)))

func _fit_screen() -> void:
	var screen := get_viewport_rect().size
	unit = minf(screen.x / LEAST_WIDTH, screen.y / BOARD.y)
	view = screen / unit
	start = ((view - BOARD) / 2.0).max(Vector2.ZERO).round()
	moon = start + Vector2(clampf(view.x - start.x - BOARD.x + MOON_PLACE.x, MOST_LEFT_MOON, MOON_PLACE.x), MOON_PLACE.y)
	leaderboard.position = start * unit
	leaderboard.scale = Vector2.ONE * unit / PIXELS_PER_UNIT

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * unit)
	draw_rect(Rect2(Vector2.ZERO, view), Color.BLACK)
	_draw_dust()
	DrawnSky.draw_stars(self, view, Vector2(0, clock * STAR_SPEED))
	draw_texture(paths, moon - paths.get_size() / 2.0)
	draw_texture(MOON, moon - MOON.get_size() / 2.0)
	draw_rect(Rect2(start + LIST_AREA.position, LIST_AREA.size), Color.BLACK)
	draw_set_transform(Vector2.ZERO)
	var ink := PixelInk.new(self, unit)
	for i in leaders.size():
		if is_finished and i == 0:
			_draw_winner(ink)
		else:
			_draw_rocket(ink, i)
	if has_new_score:
		_draw_you(ink)

func _draw_dust() -> void:
	DrawnSky.draw_dust(self, view, Vector2(0, clock * STAR_SPEED * DrawnSky.DUST_SPEED))
	var from := start.x + DUST_FROM
	draw_rect(Rect2(0, 0, from, view.y), Color.BLACK)
	var corners := PackedVector2Array([Vector2(from, 0), Vector2(from + DUST_FADE, 0), Vector2(from + DUST_FADE, view.y), Vector2(from, view.y)])
	draw_polygon(corners, PackedColorArray([Color.BLACK, Color(Color.BLACK, 0), Color(Color.BLACK, 0), Color.BLACK]))

func _place_on(path: float, degrees: float) -> Vector2:
	return (moon + Vector2.from_angle(deg_to_rad(degrees)) * path).round()

func _angle_of(index: int) -> float:
	var edge := clampf((view.x - ROCKET_EDGE - moon.x) / PATHS[index], -1.0, 1.0)
	var sway := 0.0 if is_finished else sin(clock * 0.5 + index * 2.0) * SWAY
	return maxf(ROCKET_ANGLES[index], rad_to_deg(acos(edge))) + sway

func _draw_rocket(ink: PixelInk, index: int) -> void:
	var angle := _angle_of(index)
	var color := ROCKET_COLORS[index]
	if not is_finished:
		_draw_trail(ink, index, angle)
	var at := _place_on(PATHS[index], angle)
	_stamp_rocket(index, at)
	var place := str(index + 1) + Rank.get_ordinal_suffix(index + 1)
	if index == 0:
		_write_before(ink, place, leaders[index], at + Vector2(-18, -3), color)
		return
	ink.block(at + Vector2(0, 16), Vector2(ink.width(leaders[index], 1.0) + 4.0, 22), Color.BLACK)
	ink.words(place, at + Vector2(2, 24), color, 1.0)
	ink.words(leaders[index], at + Vector2(2, 35), PixelInk.ICE, 1.0)

func _draw_trail(ink: PixelInk, index: int, angle: float) -> void:
	var behind := 5.0 + fposmod(clock * TRAIL_SPEED, TRAIL_STEP)
	while behind < TRAIL_LENGTH:
		var size := 2.0 if behind < TRAIL_THIN_FROM else 1.0
		ink.block(_place_on(PATHS[index], angle - behind), Vector2(size, size), ROCKET_COLORS[index])
		behind += TRAIL_STEP

func _stamp_rocket(index: int, at: Vector2) -> void:
	draw_set_transform(at * unit, ROCKET_TURNS[index], Vector2.ONE * unit * ROCKET_ZOOM)
	draw_texture_rect_region(ROCKETS, Rect2(-ROCKET_SIZE / 2.0, ROCKET_SIZE), Rect2(Vector2(index * ROCKET_SIZE.x, 0), ROCKET_SIZE))
	draw_set_transform(Vector2.ZERO)

func _draw_winner(ink: PixelInk) -> void:
	var gold := ROCKET_COLORS[0]
	var flag := moon + FLAG
	ink.block(flag, Vector2(1, FLAG_POLE), ROCKET_COLORS[1])
	ink.block(flag + Vector2(1, 0), Vector2(11, 7), gold)
	for y in [0, 5]:
		ink.block(flag + Vector2(12, y), Vector2(2, 2), gold)
	ink.block(moon + Vector2(GROUND_LINE.x, GROUND), Vector2(GROUND_LINE.y, 1), GROUND_COLOR)
	for x in GROUND_DOTS:
		ink.block(moon + Vector2(x, GROUND), Vector2(2, 1), GROUND_DOT_COLOR)
	_stamp_rocket(0, moon + LANDING)
	_write_before(ink, "1st", leaders[0], moon + WINNER_NAME, gold)

func _draw_you(ink: PixelInk) -> void:
	var at := _place_on(YOUR_PATH, YOUR_ANGLE + sin(clock * 0.4) * SWAY)
	var size := ASTRONAUT_PART.size * ASTRONAUT_ZOOM
	draw_texture_rect_region(ASTRONAUT, Rect2((at - Vector2(0, 4) - size / 2.0) * unit, size * unit), ASTRONAUT_PART)
	_write_before(ink, "You", your_place, at - Vector2(20, 3), PixelInk.TEAL)

func _write_before(ink: PixelInk, title: String, words: String, at: Vector2, color: Color) -> void:
	ink.words(title, at - Vector2(ink.width(title, 1.0), 0), color, 1.0)
	ink.words(words, at + Vector2(-ink.width(words, 1.0), 11), PixelInk.ICE, 1.0)
