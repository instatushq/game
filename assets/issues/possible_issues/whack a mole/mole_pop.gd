## A hit mole, drawn in its own pixels: squashed flat, then burst into pieces.
class_name MolePop extends Node2D

const SQUASH_TIME: float = 0.075
const BURST_TIME: float = 0.545
const CENTER := Vector2(14, 16)
const FALL: float = 150.0
const SQUASHED_ROWS: Array[int] = [13, 17, 19, 19, 19, 17, 11]
const SQUASHED_FACE: Array[Vector2] = [
	Vector2(8, 16), Vector2(9, 17), Vector2(8, 18),
	Vector2(20, 16), Vector2(19, 17), Vector2(20, 18),
	Vector2(13, 19), Vector2(14, 19), Vector2(15, 19),
]
const WHITE := Color("f7f8f8")
const BLUE := {
	"edge": Color("25e9b4"), "rim": Color("00b093"), "light": Color("36b5f5"),
	"body": Color("2684ce"), "shade": Color("0a4ca0"), "ink": Color("091e4d"),
	"pieces": [Color("36b5f5"), Color("2684ce"), Color("25e9b4"), Color("cbdbfc"), Color("0a4ca0")],
}
const GOLD := {
	"edge": Color("ffe2a0"), "rim": Color("ffb547"), "light": Color("ffe2a0"),
	"body": Color("ffb547"), "shade": Color("8a4a12"), "ink": Color("3a1a10"),
	"pieces": [Color("ffb547"), Color("ffe2a0"), WHITE, Color("ffb547"), Color("8a4a12")],
}

var _look: Dictionary = BLUE
var _age: float = 0.0
var _pieces: Array[Dictionary] = []

func _ready() -> void:
	visible = false
	set_process(false)

func start(is_gold: bool) -> void:
	_look = GOLD if is_gold else BLUE
	_age = 0.0
	_pieces.clear()
	var count := 20 if is_gold else 16
	for i in count:
		var angle := -3.05 + 2.96 * i / (count - 1) + randf_range(-0.15, 0.15)
		_pieces.append({
			"speed": Vector2.from_angle(angle) * randf_range(34, 68) * Vector2(1.15, 1.25),
			"floor": randi_range(20, 24),
			"size": 3 - i % 3,
			"color": _look.pieces[i % _look.pieces.size()],
		})
	visible = true
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	_age += delta
	if _age > SQUASH_TIME + BURST_TIME:
		visible = false
		set_process(false)
	queue_redraw()

func _draw() -> void:
	if _age < SQUASH_TIME:
		_draw_squashed()
		_draw_impact()
		return
	var time := _age - SQUASH_TIME
	_draw_ring(time)
	_draw_pieces(time)
	if _look == GOLD:
		_draw_star(Vector2(CENTER.x, roundf(10 - time * 14)))

func _block(at: Vector2, color: Color, area := Vector2.ONE) -> void:
	draw_rect(Rect2(at.round(), area), color)

func _draw_squashed() -> void:
	for i in SQUASHED_ROWS.size():
		var width := SQUASHED_ROWS[i]
		var left := Vector2(CENTER.x - (width - 1) / 2.0, 15 + i)
		_block(left, _squashed_color(i), Vector2(width, 1))
		if i in range(1, 5):
			_block(left, _look.rim)
			_block(left + Vector2(width - 1, 0), _look.rim)
	for dot in SQUASHED_FACE:
		_block(dot, _look.ink)

func _squashed_color(row: int) -> Color:
	if row == 0: return _look.edge
	if row == 1: return _look.light
	if row > 4: return _look.shade
	return _look.body

func _draw_impact() -> void:
	var is_new := _age < SQUASH_TIME / 2
	var color: Color = WHITE if is_new else _look.edge
	var gap := 0 if is_new else 2
	for side in [-1, 1]:
		for i in (3 if is_new else 2):
			_block(Vector2(CENTER.x + side * (12 + gap + i), 17), color)
			_block(Vector2(CENTER.x + side * (11 + gap + i), 12 - i), color)

func _draw_ring(time: float) -> void:
	if time > 0.2: return
	var color: Color = _look.edge if time < 0.1 else _look.rim
	for i in 12:
		_block(CENTER + Vector2.from_angle(TAU * i / 12) * (7 + time * 62) * Vector2(1, 0.62), color)

func _draw_pieces(time: float) -> void:
	var progress := time / BURST_TIME
	for i in _pieces.size():
		if progress > 0.72 and i % 2 == 1: continue
		var piece := _pieces[i]
		var at: Vector2 = Vector2(CENTER.x, 15) + piece.speed * time + Vector2(0, FALL * time * time)
		at.y = minf(at.y, piece.floor)
		var width: int = 1 if progress > 0.8 else piece.size
		_block(at, piece.color, Vector2(width, width))
		if width == 3:
			_block(at, _look.edge, Vector2(3, 1))

func _draw_star(at: Vector2) -> void:
	_block(at - Vector2(3, 0), _look.edge, Vector2(7, 1))
	_block(at - Vector2(0, 3), _look.edge, Vector2(1, 7))
	_block(at - Vector2(1, 0), WHITE, Vector2(3, 1))
	_block(at - Vector2(0, 1), WHITE, Vector2(1, 3))
