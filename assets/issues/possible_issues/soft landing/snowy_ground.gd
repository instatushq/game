class_name SnowyGround extends RefCounted

## Painted hills with snow on top and old walls inside. Each piece is painted once and then reused.

const PIECE: int = 96
const TALL: int = 373
const STEP: float = 4.0
const SNOW := Color("f4fcff")
const SNOW_SHADE := Color("9cdcff")
const HILL := [Color("3a5ae0"), Color("2440b8")]
const HILL_IN_SHADE := [Color("1c2a96"), Color("16217c")]
const DEEP := Color("0e1660")
const BRICK := Color("3450c8")
const BRICK_EDGE := Color("6f8cf4")
const CAVE := Color("0a0f45")
const STONE_EDGE := Color("7c95ff")
const HOUSE := Color("101a6c")
const WINDOW := Color("ffb547")

var _pieces: Dictionary[int, ImageTexture] = {}

static func height_at(ground: PackedVector2Array, x: float) -> float:
	var i := _part_at(ground, x)
	return lerpf(ground[i].y, ground[i + 1].y, clampf(inverse_lerp(ground[i].x, ground[i + 1].x, x), 0.0, 1.0))

static func _part_at(ground: PackedVector2Array, x: float) -> int:
	for i in range(ground.size() - 2, 0, -1):
		if x >= ground[i].x:
			return i
	return 0

func draw(canvas: CanvasItem, view: Vector2, view_x: float, ground: PackedVector2Array) -> void:
	var first := floori(view_x / PIECE)
	for number in range(first, floori((view_x + view.x) / PIECE) + 1):
		if not _pieces.has(number):
			_pieces[number] = _paint(number * PIECE, ground)
		canvas.draw_texture(_pieces[number], Vector2(roundf(number * PIECE - view_x), 0))
	_pieces.erase(first - 4)

func _paint(from: int, ground: PackedVector2Array) -> ImageTexture:
	var image := Image.create_empty(PIECE, TALL, false, Image.FORMAT_RGBA8)
	for column in PIECE:
		var x := from + column
		var middle := floorf(x / STEP) * STEP + STEP / 2.0
		var part := _part_at(ground, middle)
		_paint_column(image, column, x, roundi(height_at(ground, middle)), ground[part + 1].y > ground[part].y + 1.0)
	return ImageTexture.create_from_image(image)

func _paint_column(image: Image, column: int, x: int, top: int, is_falling: bool) -> void:
	var colors := HILL_IN_SHADE if is_falling else HILL
	var deep := 40 + _pick(x, 22, 29, 5) * 12
	_fill(image, column, top, TALL, colors[0])
	_fill(image, column, top + deep, TALL, colors[1])
	_fill(image, column, top + deep + 46 + _pick(x, 34, 41, 4) * 10, TALL, DEEP)
	_paint_bricks(image, column, x, top)
	_paint_cave(image, column, x, top)
	_paint_house(image, column, x, top)
	var snow := 3 + _pick(x, 11, 37, 4) * 2
	_fill(image, column, top, snow, SNOW)
	_fill(image, column, top + snow, 3, SNOW_SHADE)

func _paint_bricks(image: Image, column: int, x: int, top: int) -> void:
	var within := posmod(x, 96)
	if _pick(x, 96, 53, 3) == 1 or within <= 14 or within >= 78:
		return
	for row in 4:
		var place := x + row * 11
		var reach := 30 + _pick(place, 22, 17, 3) * 6
		if posmod(place, 22) < 20 and absi(within - 46) + row * 6 < reach:
			_fill(image, column, top + 58 + row * 13, 11, BRICK)
			_fill(image, column, top + 58 + row * 13, 2, BRICK_EDGE)

func _paint_cave(image: Image, column: int, x: int, top: int) -> void:
	var from_middle := absi(posmod(x + 425, 480) - 60)
	if from_middle >= 32:
		return
	var arch := top + 48 + roundi(pow(floorf(from_middle / 8.0), 2.0) * 1.6)
	_fill(image, column, arch, TALL, CAVE)
	_fill(image, column, arch - 3, 3, STONE_EDGE)

func _paint_house(image: Image, column: int, x: int, top: int) -> void:
	var within := posmod(x, 240)
	if within <= 40 or within >= 86:
		return
	_fill(image, column, top + 34, 26, HOUSE)
	_fill(image, column, top + 34, 2, STONE_EDGE)
	if (within > 48 and within < 54) or (within > 72 and within < 78):
		_fill(image, column, top + 42, 8, WINDOW)

func _fill(image: Image, column: int, y: int, tall: int, color: Color) -> void:
	image.fill_rect(Rect2i(column, y, 1, tall), color)

## The same number for every pixel of a block, so the edges step instead of being straight.
func _pick(x: int, wide: int, mix: int, choices: int) -> int:
	return absi(floori(float(x) / wide) * mix) % choices
