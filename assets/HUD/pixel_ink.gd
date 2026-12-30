class_name PixelInk

## Text and small shapes on the same pixel grid as the mini games, where the screen is 373 pixels high.

const FONT := preload("res://fonts/munro-small.ttf")
const NAVY := Color("070918eb")
const SHADE := Color("070918")
const GOLD := Color("ffe2a0")
const TEAL := Color("25e9b4")
const LIGHT_TEAL := Color("a9f5dc")
const RED := Color("ff4d4f")
const PALE_RED := Color("ff9a8c")
const ORANGE := Color("ffb547")
const BLUE := Color("2684ce")
const LIGHT_BLUE := Color("36b5f5")
const ICE := Color("cbdbfc")
const BOLT := [[3, 0, 3], [2, 1, 3], [1, 2, 3], [0, 3, 6], [3, 4, 2], [2, 5, 2], [1, 6, 2]]
const STONE := Color("141a44")
const STONE_LIGHT := Color("3a4596")
const STONE_DARK := Color("0a0e28")
const LAVENDER := Color("a9b8ff")
const KEY := Color("e9f6ff")
const KEY_LIGHT := Color("eafff8")
const KEY_DARK := Color("8fa0e0")
const KEY_TALL: float = 15.0
## Three screen pixels for each pixel of the font, so the finer digits stay sharp.
const SHARPNESS: float = 3.0
const FONT_SIZE: int = 30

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
	return _font.get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x * zoom / SHARPNESS

func rows_of(text: String, wide: float, zoom: float) -> PackedStringArray:
	var rows := PackedStringArray([""])
	for word in text.split(" ", false):
		var longer := (rows[-1] + " " + word).strip_edges()
		if rows[-1] != "" and width(longer, zoom) > wide:
			rows.append(word)
		else:
			rows[-1] = longer
	return rows

func words(text: String, at: Vector2, color: Color, zoom: float = 1.5, outlined: bool = false) -> void:
	paper.draw_set_transform(at * unit, 0.0, Vector2.ONE * unit * zoom / SHARPNESS)
	if outlined:
		for offset in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			_write(text, offset * SHARPNESS, Color(SHADE, color.a))
	_write(text, Vector2.ZERO, color)
	paper.draw_set_transform(Vector2.ZERO)

func words_centered(text: String, at: Vector2, color: Color, zoom: float = 1.5, outlined: bool = false) -> void:
	words(text, at - Vector2(width(text, zoom) / 2.0, 0), color, zoom, outlined)

func _write(text: String, at: Vector2, color: Color) -> void:
	paper.draw_string(_font, at, text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color)

func words_until(text: String, right: Vector2, color: Color, zoom: float = 1.5, outlined: bool = false) -> void:
	words(text, right - Vector2(width(text, zoom), 0), color, zoom, outlined)

## A dark sign. When it hangs, two rods hold it from the top of the screen.
func slab(at: Vector2, size: Vector2, is_hanging: bool = false) -> void:
	if is_hanging:
		for x in [at.x + 14.0, at.x + size.x - 17.0]:
			block(Vector2(x, 0), Vector2(3, at.y), STONE_DARK)
			block(Vector2(x + 2, 0), Vector2(1, at.y), STONE_LIGHT)
	block(at + Vector2(3, 4), size, SHADE)
	block(at + Vector2(4, 0), size - Vector2(8, 0), STONE)
	block(at + Vector2(0, 4), size - Vector2(0, 8), STONE)
	block(at + Vector2(4, 0), Vector2(size.x - 8, 2), STONE_LIGHT)
	block(at + Vector2(4, size.y - 2), Vector2(size.x - 8, 2), STONE_DARK)

func key_width(name: String, zoom: float = 1.5) -> float:
	return maxf(KEY_TALL, roundf(width(name, zoom)) + 9.0)

func key(name: String, at: Vector2, is_lit: bool = false) -> void:
	var wide := key_width(name)
	block(at + Vector2(1, 3), Vector2(wide, KEY_TALL), STONE_DARK)
	block(at, Vector2(wide, KEY_TALL), KEY_LIGHT if is_lit else KEY)
	block(at + Vector2(0, KEY_TALL - 2), Vector2(wide, 2), KEY_DARK)
	words(name, at + Vector2(roundf((wide - width(name, 1.5) + 1.5) / 2.0), 11), STONE)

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
