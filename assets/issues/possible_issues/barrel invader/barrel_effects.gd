## Pieces and explosions, drawn over the ship.
class_name BarrelEffects extends Node2D

const EXPLOSION := preload("res://assets/issues/possible_issues/barrel invader/barrels/explosion.png")
const EXPLOSION_CELL := Vector2(106, 110)
const EXPLOSION_STRIDE: float = 106.4
const FRAME_TIME: float = 0.06
const LAST_FRAME: int = 8
const AIR: float = 0.12
const WEIGHT: float = 30.0

const BLUE: Array[Color] = [Color("36b5f5"), Color("2684ce"), Color("25e9b4"), Color("0a4ca0")]
const GOLD: Array[Color] = [Color("ffe2a0"), Color("ffb547"), Color("f7f8f8")]
const FIRE: Array[Color] = [Color("ffe2a0"), Color("ffb547"), Color("ff4d4f")]
const SHOT: Array[Color] = [Color("f7f8f8"), Color("a9f5dc")]

var _pieces: Array[Dictionary] = []
var _explosions: Array[Dictionary] = []

func pieces(at: Vector2, count: int, colors: Array[Color], reach: float) -> void:
	for i in count:
		_pieces.append({
			"at": at,
			"speed": Vector2.from_angle(randf() * TAU) * randf_range(0.3, 1.0) * reach,
			"color": colors[i % colors.size()],
			"side": 3 if randf() < 0.4 else 2,
			"age": 0.0,
			"life": randf_range(0.35, 0.8),
		})

func explosion(at: Vector2, first_frame: int = 1) -> void:
	_explosions.append({"at": at, "age": first_frame * FRAME_TIME})

func _process(delta: float) -> void:
	if _pieces.is_empty() and _explosions.is_empty():
		return
	for piece in _pieces:
		piece.age += delta
		piece.at += piece.speed * delta
		piece.speed = piece.speed * pow(AIR, delta) + Vector2(0, WEIGHT * delta)
	for blast in _explosions:
		blast.age += delta
	_pieces = _pieces.filter(func(piece): return piece.age < piece.life)
	_explosions = _explosions.filter(func(blast): return blast.age < FRAME_TIME * (LAST_FRAME + 1))
	queue_redraw()

func _draw() -> void:
	for blast in _explosions:
		var frame := int(blast.age / FRAME_TIME)
		draw_texture_rect_region(EXPLOSION, Rect2((blast.at - EXPLOSION_CELL / 2.0).round(), EXPLOSION_CELL), Rect2(Vector2(roundf(frame * EXPLOSION_STRIDE), 0), EXPLOSION_CELL))
	for piece in _pieces:
		var side: int = 1 if piece.age / piece.life > 0.7 else piece.side
		draw_rect(Rect2(piece.at.round(), Vector2(side, side)), piece.color)
