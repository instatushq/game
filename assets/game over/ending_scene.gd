class_name EndingScene

## The ship going down behind a row of towers, one tower for each stretch of the run.
## Green means the power was fine, gold means it was low and red means it was almost gone.

const SKY := preload("res://assets/game over/ending_sky.png")
const SHIP := preload("res://assets/game over/ending_ship.png")
const BIG_SHIP := preload("res://assets/game over/ending_ship_big.png")
const GROUND := Color("0b0e36")
const STAR := Color("a9b8ff")
const STAR_EVERY: float = 38.0
const STAR_SEED: int = 9
const GOOD_POWER: float = 50.0
const LOW_POWER: float = 25.0
const PITCH: float = 14.8
const TOWER_SHARE: float = 0.7
const TOWER_COLORS := [
	[Color("bbfff6"), Color("25e9b4"), Color("149a92"), Color("14566e")],
	[Color("ffe9b0"), Color("ffb547"), Color("d4604c"), Color("6e2860")],
	[Color("ffc0b0"), Color("ff4d4f"), Color("b82a58"), Color("5c1e58")],
]
const SHORTEST: Array[float] = [1.0, 0.8, 0.56]
const TALLEST: Array[float] = [1.0, 0.9, 0.7]
const SLOPE: Array[float] = [0.0, 0.35, 0.75]
const SHADE_TALL: float = 0.4
const FOOT_TALL: float = 0.14
const GLOW := [
	[48.0, Color("7a2a8c61")], [31.0, Color("b0308273")], [17.0, Color("ff5a5ab3")], [8.0, Color("ffe0a0f2")]
]
const FLAME: Array[Color] = [
	Color("ffe9b0"), Color("ffb547"), Color("ff8a4f"), Color("ff4d4f"), Color("c02a56"), Color("7a2a86"), Color("43308f")
]
const FLIGHT := Vector2(0.598, 0.801)
const NOSE: float = 40.0
const TAIL: float = 24.0
const FLIGHT_LENGTH: float = 260.0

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

var wide: float
var margin: float
var ground: float
var tower_tall: float
var ship_at: Vector2
var ship_size: float = 0.85
var trail: float = 84.0
var towers: PackedInt32Array

func set_towers(power_log: PackedFloat32Array) -> void:
	var count := roundi((wide - margin * 2.0) / PITCH)
	towers = states_of(power_log, count)

static func states_of(power_log: PackedFloat32Array, count: int) -> PackedInt32Array:
	var states := PackedInt32Array()
	for i in count:
		var from := i * power_log.size() / count
		var until := maxi(from + 1, (i + 1) * power_log.size() / count)
		var total := 0.0
		for power in power_log.slice(from, until):
			total += power
		states.append(_state_of(total / (until - from)))
	states[-1] = 2
	return states

static func _state_of(power: float) -> int:
	if power >= GOOD_POWER:
		return 0
	return 1 if power >= LOW_POWER else 2

## Large numbers, drawn block by block. Each row of a digit is five bits wide.
static func paint_time(ink: PixelInk, time_words: String, at: Vector2, block: float) -> void:
	var left := at.x
	for letter in time_words:
		var rows: Array = DIGITS[letter]
		var all_rows: int = rows.reduce(func(sum: int, row: int) -> int: return sum | row, 0)
		var columns := range(DIGIT_WIDE).filter(func(column: int) -> bool: return all_rows & (16 >> column))
		for row in DIGIT_TALL:
			for i in columns.size():
				if rows[row] & (16 >> columns[i]):
					ink.block(Vector2(left + i * block, at.y - (DIGIT_TALL - row) * block), Vector2(block, block), Color.WHITE)
		left += (columns.size() + 1) * block

## Risen goes from 0 to 1 while the towers come up, flown while the ship comes down.
func paint(ink: PixelInk, risen: float = 1.0, flown: float = 1.0) -> void:
	_paint_sky(ink)
	var ship := (ship_at - FLIGHT * FLIGHT_LENGTH * (1.0 - flown)).round()
	_paint_glow(ink, ship + FLIGHT * NOSE * ship_size, flown)
	for i in towers.size():
		var own_rise := clampf(risen * 2.0 - float(i) / towers.size(), 0.0, 1.0)
		_paint_tower(ink, i, ease(own_rise, 0.3))
	_paint_ship(ink, ship)

func _paint_sky(ink: PixelInk) -> void:
	var zoom := maxf(1.0, ceilf(wide / SKY.get_width()))
	var from := (SKY.get_width() - wide / zoom) / 2.0
	var tall := ground / zoom
	var part := Rect2(roundf(from), SKY.get_height() - tall, wide / zoom, tall)
	ink.paper.draw_texture_rect_region(SKY, Rect2(0, 0, wide * ink.unit, ground * ink.unit), part)
	var luck := RandomNumberGenerator.new()
	luck.seed = STAR_SEED
	for i in int(wide / STAR_EVERY):
		var at := Vector2((i + luck.randf()) * STAR_EVERY, luck.randf() * ground * 0.45).floor()
		if at.x > wide * 0.45 or at.y < 16.0:
			ink.block(at, Vector2.ONE * (2.0 if i % 5 == 0 else 1.0), STAR)

func _paint_glow(ink: PixelInk, middle: Vector2, strength: float) -> void:
	for ring in GLOW:
		var reach: float = ring[0]
		var color := Color(ring[1], ring[1].a * strength)
		var row := snappedf(middle.y - reach, 3.0)
		while row < minf(ground, middle.y + reach * 0.8):
			var off := row + 1.0 - middle.y
			var half := snappedf(sqrt(maxf(0.0, reach * reach - off * off)) * 1.12, 3.0)
			ink.block(Vector2(snappedf(middle.x, 3.0) - half, row), Vector2(half * 2.0, minf(3.0, ground - row)), color)
			row += 3.0

func _paint_tower(ink: PixelInk, index: int, risen: float) -> void:
	var state := towers[index]
	var colors: Array = TOWER_COLORS[state]
	var pitch := (wide - margin * 2.0) / towers.size()
	var tower_wide := roundf(pitch * TOWER_SHARE)
	var left := roundf(margin + (index + 0.5) * pitch - tower_wide / 2.0)
	var luck := RandomNumberGenerator.new()
	luck.seed = index * 5 + 1
	var tall := roundf(tower_tall * luck.randf_range(SHORTEST[state], TALLEST[state]) * risen)
	var leans_left := luck.randf() < 0.5
	for column in range(0, int(tower_wide), 2):
		var step := column if leans_left else int(tower_wide) - 2 - column
		var top := ground - maxf(0.0, tall - floorf(step * SLOPE[state] / 2.0) * 2.0)
		var at := left + column
		var column_wide := minf(2.0, tower_wide - column)
		_paint_column(ink, at, column_wide, top, colors)

func _paint_column(ink: PixelInk, left: float, column_wide: float, top: float, colors: Array) -> void:
	var shade := maxf(top, ground - floorf(tower_tall * SHADE_TALL))
	var foot := maxf(top, ground - floorf(tower_tall * FOOT_TALL))
	ink.block(Vector2(left, top), Vector2(column_wide, ground - top), colors[1])
	ink.block(Vector2(left, shade), Vector2(column_wide, ground - shade), colors[2])
	ink.block(Vector2(left, foot), Vector2(column_wide, ground - foot), colors[3])
	ink.block(Vector2(left, top), Vector2(column_wide, minf(2.0, ground - top)), colors[0])

func _paint_ship(ink: PixelInk, at: Vector2) -> void:
	var tail := at - FLIGHT * TAIL * ship_size
	for i in range(0, int(trail), 2):
		var far := i / trail
		if far > 0.55 and (i / 7) % 2 == 1:
			continue
		var thick := maxf(2.0, roundf(7.5 * ship_size * pow(1.0 - far, 1.1) / 2.0) * 2.0)
		var place := ((tail - FLIGHT * i - Vector2.ONE * thick / 2.0) / 2.0).round() * 2.0
		ink.block(place, Vector2.ONE * thick, FLAME[mini(FLAME.size() - 1, int(far * 7.2))])
	var picture := BIG_SHIP if ship_size > 0.9 else SHIP
	var size := picture.get_size()
	ink.paper.draw_texture_rect(picture, Rect2((at - size / 2.0) * ink.unit, size * ink.unit), false)
