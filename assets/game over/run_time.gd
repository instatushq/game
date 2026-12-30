class_name RunTime

## How long a run lasted, in large pixel digits with small units, such as 4 min 12 sec.

const DIGITS := {
	"0": [14, 17, 17, 17, 17, 17, 14],
	"1": [4, 12, 4, 4, 4, 4, 14],
	"2": [30, 1, 1, 14, 16, 16, 31],
	"3": [30, 1, 1, 14, 1, 1, 30],
	"4": [17, 17, 17, 31, 1, 1, 1],
	"5": [31, 16, 16, 30, 1, 1, 30],
	"6": [14, 16, 16, 30, 17, 17, 14],
	"7": [31, 1, 2, 2, 4, 4, 4],
	"8": [14, 17, 17, 14, 17, 17, 14],
	"9": [14, 17, 17, 15, 1, 1, 14],
	":": [0, 0, 0, 0, 1, 0, 1],
}
const DIGIT_WIDE: int = 5
const DIGIT_TALL: int = 7
const SMALLEST_BLOCK: float = 3.0
const UNIT_ZOOM: float = 0.3125
const UNIT_GAP: float = 0.9
const LEAST_UNIT_GAP: float = 6.0
const NUMBER_GAP: float = 0.4
const HOP_TALL: float = 0.75
const HOP_TIME: float = 0.22
const HOP_DELAY: float = 0.05
const NO_HOP: float = -1.0

static func words_of(seconds: int, is_counting: bool = false) -> String:
	if seconds < 60:
		return "%d sec" % seconds
	return ("%d min %02d sec" if is_counting else "%d min %d sec") % [seconds / 60, seconds % 60]

## The digits shrink until they fit. Hop is how long ago they were shaken.
static func paint(ink: PixelInk, words: String, at: Vector2, block: float, most: float, color := Color.WHITE, hop: float = NO_HOP) -> void:
	while block > SMALLEST_BLOCK and _width(ink, words, block) > most:
		block -= 1.0
	var left := at.x
	var digits_before := 0
	for word in words.split(" "):
		if word.is_valid_int():
			_paint_number(ink, word, Vector2(left, at.y), block, color, hop - digits_before * HOP_DELAY)
			digits_before += word.length()
		else:
			ink.words(word, Vector2(left, at.y), Color.WHITE, _unit_zoom(block))
		left += _word_width(ink, word, block)

static func _unit_gap(block: float) -> float:
	return maxf(LEAST_UNIT_GAP, UNIT_GAP * block)

static func _unit_zoom(block: float) -> float:
	return maxf(1.0, snappedf(block * UNIT_ZOOM, 0.5))

static func _width(ink: PixelInk, words: String, block: float) -> float:
	var wide := 0.0
	for word in words.split(" "):
		wide += _word_width(ink, word, block)
	return wide - _unit_gap(block)

static func _word_width(ink: PixelInk, word: String, block: float) -> float:
	if not word.is_valid_int():
		return roundf(ink.width(word, _unit_zoom(block)) + _unit_gap(block))
	return word.length() * (DIGIT_WIDE + 1) * block + roundf(NUMBER_GAP * block)

static func _paint_number(ink: PixelInk, number: String, at: Vector2, block: float, color: Color, hop: float) -> void:
	for i in number.length():
		var rise := sin(clampf((hop - i * HOP_DELAY) / HOP_TIME, 0.0, 1.0) * PI) * HOP_TALL * block
		var corner := at + Vector2(i * (DIGIT_WIDE + 1) * block, -DIGIT_TALL * block - roundf(rise))
		for row in DIGIT_TALL:
			for column in DIGIT_WIDE:
				if DIGITS[number[i]][row] & (16 >> column):
					ink.block(corner + Vector2(column, row) * block, Vector2(block, block), color)
