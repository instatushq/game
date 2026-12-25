class_name PixelInk

## Text and small shapes on the same pixel grid as the mini games, where the screen is 373 pixels high.

const FONT := preload("res://fonts/munro-small.ttf")
const NAVY := Color(0.027, 0.047, 0.149, 0.92)
const SHADE := Color("050817")
const GOLD := Color("ffd65a")
const TEAL := Color("38e0c8")
const LIGHT_TEAL := Color("8dfff0")
const RED := Color("ff6a78")
const PALE_RED := Color("ff8a96")
const ORANGE := Color("ffb36b")
const BLUE := Color("4d8dff")
const LIGHT_BLUE := Color("8fc6ff")
const ICE := Color("d9f2ff")
const BOLT := [[3, 0, 3], [2, 1, 3], [1, 2, 3], [0, 3, 6], [3, 4, 2], [2, 5, 2], [1, 6, 2]]
const FONT_SIZE: int = 10

static var _font: FontFile

var paper: CanvasItem
var unit: float

func _init(on: CanvasItem, pixel: float) -> void:
	paper = on
	unit = pixel
	if _font == null:
		_font = FONT.duplicate()
		_font.clear_cache()
		_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED

func block(at: Vector2, size: Vector2, color: Color) -> void:
	paper.draw_rect(Rect2(at * unit, size * unit), color)

func width(text: String, zoom: float) -> float:
	return _font.get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x * zoom

func words(text: String, at: Vector2, color: Color, zoom: float = 1.5, outlined: bool = false) -> void:
	paper.draw_set_transform(at * unit, 0.0, Vector2.ONE * unit * zoom)
	if outlined:
		for offset in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			_write(text, offset, Color(SHADE, color.a))
	_write(text, Vector2.ZERO, color)
	paper.draw_set_transform(Vector2.ZERO)

func words_centered(text: String, at: Vector2, color: Color, zoom: float = 1.5, outlined: bool = false) -> void:
	words(text, at - Vector2(width(text, zoom) / 2.0, 0), color, zoom, outlined)

func _write(text: String, at: Vector2, color: Color) -> void:
	paper.draw_string(_font, at, text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color)

func panel(at: Vector2, size: Vector2, edge: Color, strength: float = 1.0) -> void:
	var fill := Color(NAVY, NAVY.a * strength)
	var line := Color(edge, edge.a * strength)
	block(at + Vector2(2, 0), size - Vector2(4, 0), fill)
	for x in [0.0, size.x - 2.0]:
		block(at + Vector2(x, 2), Vector2(2, size.y - 4), fill)
	for x in [1.0, size.x - 2.0]:
		for y in [1.0, size.y - 2.0]:
			block(at + Vector2(x, y), Vector2.ONE, line)
	for y in [0.0, size.y - 1.0]:
		block(at + Vector2(2, y), Vector2(size.x - 4, 1), line)
	for x in [0.0, size.x - 1.0]:
		block(at + Vector2(x, 2), Vector2(1, size.y - 4), line)

func bolt(at: Vector2, color: Color = GOLD) -> void:
	for row in BOLT:
		block(at + Vector2(row[0], row[1]), Vector2(row[2], 1), color)

func plus(at: Vector2, color: Color) -> void:
	block(at + Vector2(-1, -4), Vector2(3, 9), color)
	block(at + Vector2(-4, -1), Vector2(3, 3), color)
	block(at + Vector2(2, -1), Vector2(3, 3), color)

func line(from: Vector2, to: Vector2, color: Color) -> void:
	var steps := int(maxf(absf(to.x - from.x), absf(to.y - from.y)))
	var last := Vector2.INF
	for i in steps + 1:
		var at := (from.lerp(to, float(i) / maxi(steps, 1)) / 2.0).round() * 2.0
		if at != last:
			block(at - Vector2.ONE, Vector2(2, 2), color)
		last = at

func disc(at: Vector2, radius: float, color: Color) -> void:
	var y := -radius
	while y < radius:
		var half := roundf(sqrt(maxf(0.0, radius * radius - (y + 1.5) * (y + 1.5))) / 3.0) * 3.0
		block(at + Vector2(-half, y), Vector2(half * 2.0, 3), color)
		y += 3.0

func corners(at: Vector2, half: Vector2, color: Color) -> void:
	for x_side in [-1, 1]:
		for y_side in [-1, 1]:
			var corner := at + half * Vector2(x_side, y_side)
			block(corner - Vector2(6 if x_side > 0 else 0, 0), Vector2(8, 2), color)
			block(corner - Vector2(0, 4 if y_side > 0 else 0), Vector2(2, 6), color)

func power(at: Vector2, amount: int, color: Color = GOLD, outlined: bool = false) -> void:
	bolt(at + Vector2(0, -7), color)
	words("+%d%%" % amount, at + Vector2(9, 0), color, 1.5, outlined)
