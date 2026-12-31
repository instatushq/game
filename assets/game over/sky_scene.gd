class_name SkyScene

## For the best players of the month: the astronaut flies by and the ship's trail writes their place in the sky.

const SHIP := preload("res://assets/game over/sky_ship.png")
const SHIP_CELL := Vector2(152, 164)
const SHIP_ANCHOR := Vector2(70, 90)
const SHIP_COLUMNS: int = 8
const SHIP_POSES: int = 24
const POSE_PACE: float = 8.0

const LAST_PLACE: int = 10
const WRITING_TIME: float = 2.0
const WORDS_AT: float = 1.6
const LETTERS := {
	"1": [4, 12, 4, 4, 4, 4, 14],
	"S": [15, 16, 16, 14, 1, 1, 30],
	"T": [31, 4, 4, 4, 4, 4, 4],
	"N": [17, 25, 25, 21, 19, 19, 17],
	"D": [30, 17, 17, 17, 17, 17, 30],
	"R": [30, 17, 17, 30, 20, 18, 17],
	"H": [17, 17, 17, 31, 17, 17, 17],
}
const LETTER_WIDE: int = 5
const LETTER_TALL: int = 7
const LEAST_BLOCK: float = 6.0
## Smaller letters start this much lower for each step, so they stay in the middle of the sky.
const SMALLER_DROP: float = 3.0
const MOST_WIDE: float = 372.0
const SHIP_LEAD: float = 96.0
const NOSE_LENGTH: float = 75.0
const TRAIL_GAP: float = 62.0
const TRAIL_FADE: float = 50.0
const SHADE_DROP := Vector2(4, 5)

const GOLD: Array[Color] = [Color("fff8ea"), Color("fff0cc"), Color("ffe6ac"), Color("ffdb8e"), Color("ffcf74"), Color("ffc260"), Color("ffb650")]
const ICE: Array[Color] = [Color("ffffff"), Color("f4f7ff"), Color("e8eeff"), Color("dbe4ff"), Color("ccd7ff"), Color("bccaff"), Color("abbcfb")]
const BLUE: Array[Color] = [Color("eafaff"), Color("ccf1ff"), Color("aee6ff"), Color("8fd9ff"), Color("70caff"), Color("52baf8"), Color("36a8f0")]
const MINT: Array[Color] = [Color("f0fff9"), Color("d2fdee"), Color("b0f9e0"), Color("8cf5d2"), Color("68f0c6"), Color("44ecbc"), Color("25e9b4")]
const SHADES: Array[Color] = [Color("5a2f9e"), Color("4a3aa8"), Color("3a2f9e"), Color("3a2f9e")]
const FLAME: Array[Color] = [Color.WHITE, Color("fff0b8"), Color("ffd36b"), Color("ffb547"), Color("ff8a5a")]
const FLYING_FLAME: int = 7
const HOVERING_FLAME: int = 4

const SKY: Array[Color] = [Color("0d1046"), Color("1b1c70"), Color("34299a"), Color("7a3fb4")]
const BANDS: Array[float] = [172.0, 96.0, 42.0]
const BAND_STEP: float = 8.0
const GROUND := Color("08081f")
const GROUND_EDGE := Color("100d30")
const RIM := [[330.0, 2.0, Color("a04a9c")], [246.0, 2.0, Color("ffa3cc")], [182.0, 3.0, Color("ffa3cc")]]
const STAR := Color("8f9cff")
const DIM_STAR := Color("4a4fb0")
const STAR_EVERY: float = 38.0
const STAR_SEED: int = 5

var wide: float
var ground: float
var margin: float
var top: float
var most_block: float = 24.0
var zoom: float = 1.0
var clock: float = 0.0
var place: int

var _word: String
var _block: float
var _top: float
var _letters: Array[Dictionary] = []
var _word_wide: float
var _stars: PackedVector2Array = []

func _init(for_place: int) -> void:
	place = for_place
	_word = "%d%s" % [place, Rank.get_ordinal_suffix(place).to_upper()]

func lay_out() -> void:
	var most := minf(MOST_WIDE, wide - margin - (SHIP_LEAD + NOSE_LENGTH) * zoom)
	_block = clampf(floorf(most / _columns_of(_word)), LEAST_BLOCK, most_block)
	_top = top + (most_block - _block) * SMALLER_DROP
	_place_letters()
	_stars.clear()
	var luck := RandomNumberGenerator.new()
	luck.seed = STAR_SEED
	for i in int(wide / STAR_EVERY):
		_stars.append(Vector2((i + luck.randf()) * STAR_EVERY, 8.0 + luck.randf() * (ground - 110.0)).floor())

func words_bottom() -> float:
	return _top + LETTER_TALL * _block

func advance(delta: float) -> void:
	clock += delta

func skip() -> void:
	clock = maxf(clock, WRITING_TIME)

func can_read_words() -> bool:
	return clock >= WORDS_AT

func paint(ink: PixelInk, bottom: float) -> void:
	_paint_sky(ink)
	_paint_ground(ink, bottom)
	_paint_word(ink)
	_paint_ship(ink)

static func _rows_of(letter: String) -> Array:
	return LETTERS[letter] if LETTERS.has(letter) else RunTime.DIGITS[letter]

## The first and last column that a letter uses.
static func _span_of(letter: String) -> Vector2i:
	var first := LETTER_WIDE
	var last := 0
	for row in _rows_of(letter):
		for column in LETTER_WIDE:
			if row & (16 >> column):
				first = mini(first, column)
				last = maxi(last, column)
	return Vector2i(first, last)

static func _columns_of(word: String) -> int:
	var columns := word.length() - 1
	for letter in word:
		var span := _span_of(letter)
		columns += span.y - span.x + 1
	return columns

func _place_letters() -> void:
	_letters.clear()
	var left := 0.0
	for letter in _word:
		var span := _span_of(letter)
		_letters.append({"rows": _rows_of(letter), "left": left - span.x * _block})
		left += (span.y - span.x + 2) * _block
	_word_wide = left - _block

func _share_written() -> float:
	return clampf(clock / WRITING_TIME, 0.0, 1.0)

func _ship_x() -> float:
	var from := margin - TRAIL_GAP * zoom
	return lerpf(from, margin + _word_wide + SHIP_LEAD * zoom, _share_written())

func _paint_word(ink: PixelInk) -> void:
	var colors: Array[Color] = [GOLD, ICE, BLUE, MINT][mini(place, 4) - 1]
	for is_shade in [true, false]:
		for i in _letters.size():
			var sway := roundf(2.2 * sin(clock * 1.7 + i * 1.1))
			_paint_letter(ink, _letters[i], sway, colors, is_shade)

func _paint_letter(ink: PixelInk, letter: Dictionary, sway: float, colors: Array[Color], is_shade: bool) -> void:
	for row in LETTER_TALL:
		for column in LETTER_WIDE:
			if not letter.rows[row] & (16 >> column):
				continue
			var corner := Vector2(margin + letter.left + column * _block, _top + row * _block + sway)
			var size := _puff_size(corner.x)
			if size <= 0.0:
				continue
			corner += Vector2.ONE * (_block - size) / 2.0
			if is_shade:
				ink.block(corner + SHADE_DROP * minf(1.0, _block / 16.0), Vector2(size, size), SHADES[mini(place, 4) - 1])
			else:
				ink.block(corner, Vector2(size, size), colors[row])

## The trail leaves small puffs that swell into the blocks of the letters.
func _puff_size(x: float) -> float:
	var behind := _ship_x() - TRAIL_GAP * zoom - x
	if behind < 0.0:
		return 0.0
	if _share_written() >= 1.0:
		return _block
	var age := EndingScene.ease_out(behind / (TRAIL_FADE * zoom))
	return _block - 2.0 * floorf(_block * 0.6 * (1.0 - age) / 2.0)

func _paint_ship(ink: PixelInk) -> void:
	var at := Vector2(_ship_x(), _top + 3.1 * _block + 5.0 * sin(clock * 2.0)).round()
	for i in FLYING_FLAME if _share_written() < 1.0 else HOVERING_FLAME:
		var tall := floorf((16.0 - i * 2.2) / 2.0) * 2.0
		var corner := Vector2(-50.0 - i * 8.0, 8.0 - tall / 2.0 + roundf(sin(clock * 20.0 + i)))
		ink.block(at + corner * zoom, Vector2(8, tall) * zoom, FLAME[mini(i, FLAME.size() - 1)])
	var pose := int(clock * POSE_PACE) % SHIP_POSES
	var cell := Rect2(Vector2(pose % SHIP_COLUMNS, pose / SHIP_COLUMNS) * SHIP_CELL, SHIP_CELL)
	ink.paper.draw_texture_rect_region(SHIP, Rect2((at - SHIP_ANCHOR * zoom) * ink.unit, SHIP_CELL * zoom * ink.unit), cell)

func _paint_sky(ink: PixelInk) -> void:
	ink.block(Vector2.ZERO, Vector2(wide, ground), SKY[0])
	for band in BANDS.size():
		var x := 0.0
		while x < wide:
			var wave := 1.6 * sin(x * 0.011 + band * 2.1) + 1.3 * sin(x * 0.027 + band * 5.3) + 0.5
			var from := ground - BANDS[band] + 4.0 * roundf(wave)
			ink.block(Vector2(x, from), Vector2(BAND_STEP, ground - from), SKY[band + 1])
			x += BAND_STEP
	for i in _stars.size():
		ink.block(_stars[i], Vector2(2, 2), STAR if sin(clock * 2.0 + i * 2.0) > -0.6 else DIM_STAR)

func _paint_ground(ink: PixelInk, bottom: float) -> void:
	ink.block(Vector2(0, ground), Vector2(wide, bottom - ground), GROUND)
	ink.block(Vector2(0, ground), Vector2(wide, 5), GROUND_EDGE)
	for rim in RIM:
		var left := maxf(0.0, wide / 2.0 - rim[0])
		ink.block(Vector2(left, ground), Vector2(wide - left * 2.0, rim[1]), rim[2])
