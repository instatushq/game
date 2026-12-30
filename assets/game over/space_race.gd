class_name SpaceRace extends Node2D

## The leaderboard as a race around the broken planet: the top three fly rockets and you are the astronaut on the outer path.

const BOARD := Vector2(664, 373)
const LEAST_WIDTH: float = 511.0
const PIXELS_PER_UNIT: float = 3.75

const SKY := preload("res://assets/game over/race_sky.png")
const PLANET_PLACE := Vector2(560, 96)
const MOST_LEFT_PLANET: float = 510.0
const PATHS: Array[float] = [164.0, 195.0, 228.0]
const YOUR_PATH: float = 262.0

const ROCKETS := preload("res://assets/game over/rockets.png")
const ROCKET_SIZE := Vector2(36, 36)
## The sheet turns each rocket from facing left, at the bottom of its ring, to facing up, at the left of it.
const ROCKET_TURN: float = 7.5
const LAST_ROCKET_TURN: int = 12
const ROCKET_ANGLES: Array[float] = [158.0, 126.0, 96.0]
const ROCKET_COLORS: Array[Color] = [Color("ffb547"), Color("f7f8f8"), Color("36b5f5")]
const ROCKET_EDGE: float = 42.0
const SWAY: float = 1.5
const LONGEST_NAME: int = 12

const TRAIL_START: float = 7.0
const TRAIL_LENGTH: float = 36.0
const TRAIL_STEP: float = 2.8
const TRAIL_SPEED: float = 3.0
const TRAIL_THIN_FROM: float = 17.0

## The winner stands on the largest piece that broke off the planet.
const ROCK := Vector2(-112, 18)
const ROCK_LAYERS := [
	[Vector2(0, 0), Vector2(48, 14), Color("1c1c74")],
	[Vector2(4, 14), Vector2(39, 4), Color("15154f")],
	[Vector2(0, 0), Vector2(48, 4), Color("5b88f6")],
	[Vector2(44, 0), Vector2(4, 14), Color("f4456a")],
]
const LANDED_ROCKET := Vector2(13, 0)
const LANDING := Vector2(17, -18)
const FLAG := Vector2(35, -22)
const FLAG_POLE: float = 22.0
const WINNER_NAME := Vector2(-6, -13)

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
var unit: float
var view: Vector2
var start: Vector2
var planet: Vector2

func _ready() -> void:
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
	start = Vector2(roundf(maxf(0.0, view.x - BOARD.x) / 2.0), 0)
	planet = start + Vector2(clampf(view.x - start.x - BOARD.x + PLANET_PLACE.x, MOST_LEFT_PLANET, PLANET_PLACE.x), PLANET_PLACE.y)
	leaderboard.position = start * unit
	leaderboard.scale = Vector2.ONE * unit / PIXELS_PER_UNIT

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * unit)
	Place.draw_layer(self, view, SKY, Place.LEFT + PLANET_PLACE.x - planet.x)
	draw_rect(Rect2(0, BOARD.y, view.x, maxf(0.0, view.y - BOARD.y)), PixelInk.SHADE)
	draw_set_transform(Vector2.ZERO)
	var ink := PixelInk.new(self, unit)
	for i in leaders.size():
		if is_finished and i == 0:
			_draw_winner(ink)
		else:
			_draw_rocket(ink, i)
	if has_new_score:
		_draw_you(ink)

func _place_on(path: float, degrees: float) -> Vector2:
	return (planet + Vector2.from_angle(deg_to_rad(degrees)) * path).round()

func _angle_of(index: int) -> float:
	var edge := clampf((view.x - ROCKET_EDGE - planet.x) / PATHS[index], -1.0, 1.0)
	return maxf(ROCKET_ANGLES[index], rad_to_deg(acos(edge)))

func _draw_rocket(ink: PixelInk, index: int) -> void:
	var rest := _angle_of(index)
	var sway := 0.0 if is_finished else sin(clock * 0.5 + index * 2.0) * SWAY
	var angle := rest + sway
	var color := ROCKET_COLORS[index]
	if not is_finished:
		_draw_trail(ink, index, angle)
	var at := _place_on(PATHS[index], angle)
	var turn := clampi(roundi((rest - 90.0) / ROCKET_TURN), 0, LAST_ROCKET_TURN)
	_stamp_rocket(Vector2(turn, index), at)
	var place := str(index + 1) + Rank.get_ordinal_suffix(index + 1)
	if index == 0:
		_write_before(ink, place, leaders[index], at + Vector2(-22, -3), color)
		return
	ink.words(place, at + Vector2(-34, 24), color, 1.0)
	ink.words(leaders[index], at + Vector2(-34, 35), PixelInk.ICE, 1.0)

func _draw_trail(ink: PixelInk, index: int, angle: float) -> void:
	var behind := TRAIL_START + fposmod(clock * TRAIL_SPEED, TRAIL_STEP)
	while behind < TRAIL_LENGTH:
		var size := 2.0 if behind < TRAIL_THIN_FROM else 1.0
		ink.block(_place_on(PATHS[index], angle - behind), Vector2(size, size), ROCKET_COLORS[index])
		behind += TRAIL_STEP

func _stamp_rocket(cell: Vector2, at: Vector2) -> void:
	draw_texture_rect_region(ROCKETS, Rect2((at - ROCKET_SIZE / 2.0) * unit, ROCKET_SIZE * unit), Rect2(cell * ROCKET_SIZE, ROCKET_SIZE))

func _draw_winner(ink: PixelInk) -> void:
	var gold := ROCKET_COLORS[0]
	var rock := planet + ROCK
	for layer in ROCK_LAYERS:
		ink.block(rock + layer[0], layer[1], layer[2])
	var flag := rock + FLAG
	ink.block(flag, Vector2(1, FLAG_POLE), ROCKET_COLORS[1])
	ink.block(flag + Vector2(1, 0), Vector2(11, 7), gold)
	for y in [0, 5]:
		ink.block(flag + Vector2(12, y), Vector2(2, 2), gold)
	_stamp_rocket(LANDED_ROCKET, rock + LANDING)
	_write_before(ink, "1st", leaders[0], rock + WINNER_NAME, gold)

func _draw_you(ink: PixelInk) -> void:
	var at := _place_on(YOUR_PATH, YOUR_ANGLE + sin(clock * 0.4) * SWAY)
	var size := ASTRONAUT_PART.size * ASTRONAUT_ZOOM
	draw_texture_rect_region(ASTRONAUT, Rect2((at - Vector2(0, 4) - size / 2.0) * unit, size * unit), ASTRONAUT_PART)
	_write_before(ink, "You", your_place, at - Vector2(20, 3), PixelInk.TEAL)

func _write_before(ink: PixelInk, title: String, words: String, at: Vector2, color: Color) -> void:
	ink.words(title, at - Vector2(ink.width(title, 1.0), 0), color, 1.0)
	ink.words(words, at + Vector2(-ink.width(words, 1.0), 11), PixelInk.ICE, 1.0)
