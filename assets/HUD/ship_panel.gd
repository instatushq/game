class_name ShipPanel extends Control

## The panel next to E N.Stat: your XP, your streak and what E N.Stat says.

signal finished_talking

const UNIT: float = 1400.0 / 373.0
const COVER := Rect2(15, 305, 183, 50)
const LEFT: float = 20.0
const LINE_X: float = 87.0
const TALK := Vector2(94, 317)
const TALK_WIDE: float = 102.0
const ROW: float = 11.0
const LINE_COLOR := Color("26408c")
const DULL := Color("7f8fd0")
const SCORE_ZOOMS: Array[float] = [2.4, 2.0, 1.5]
const FLASHES: int = 3
const FLASH_TIME: float = 0.2
const LETTER_DELAY: float = 0.03
const HOLD: float = 7.0

var score: int = 0: set = _set_score
var streak: int = 0: set = _set_streak

var _rows: PackedStringArray = []
var _length: int = 0
var _said: int = 0
var _clock: float = 0.0
var _score_color := Color.WHITE
var _ink: PixelInk
var _flashing: Tween

func _ready() -> void:
	_ink = PixelInk.new(self, UNIT)
	set_process(false)

func say(line: String) -> void:
	_rows = _ink.rows_of(line, TALK_WIDE, 1.5)
	_length = "".join(_rows).length()
	_said = 0
	_clock = 0.0
	set_process(true)
	queue_redraw()

func flash_score() -> void:
	if Calm.is_on:
		return
	if _flashing:
		_flashing.kill()
	_flashing = create_tween().set_loops(FLASHES)
	for color in [PixelInk.LIGHT_BLUE, Color.WHITE]:
		_flashing.tween_callback(_color_score.bind(color))
		_flashing.tween_interval(FLASH_TIME)

func _process(delta: float) -> void:
	_clock += delta
	if _said < _length:
		_said = mini(_length, int(_clock / LETTER_DELAY))
		queue_redraw()
		if _said == _length:
			finished_talking.emit()
	elif _clock > _length * LETTER_DELAY + HOLD:
		_rows = [". . ."]
		_said = _rows[0].length()
		set_process(false)
		queue_redraw()

func _color_score(color: Color) -> void:
	_score_color = color
	queue_redraw()

func _set_score(amount: int) -> void:
	score = amount
	queue_redraw()

func _set_streak(amount: int) -> void:
	streak = amount
	queue_redraw()

func _score_zoom() -> float:
	for zoom in SCORE_ZOOMS:
		if LEFT + _ink.width(str(score), zoom) + _ink.width("XP", 1.5) + 5.0 < LINE_X:
			return zoom
	return SCORE_ZOOMS[-1]

func _draw() -> void:
	_ink.block(COVER.position, COVER.size, PixelInk.SHADE)
	var zoom := _score_zoom()
	_ink.words(str(score), Vector2(LEFT, 323), _score_color, zoom)
	_ink.words("XP", Vector2(LEFT + 2.0 + _ink.width(str(score), zoom), 323), PixelInk.GOLD)
	if streak > 1:
		_ink.words("Streak", Vector2(LEFT, 346), DULL)
		_ink.words("x%d" % streak, Vector2(LEFT + 4.0 + _ink.width("Streak", 1.5), 346), PixelInk.GOLD)
	_ink.block(Vector2(LINE_X, 309), Vector2(1, 42), LINE_COLOR)
	var left := _said
	for i in _rows.size():
		_ink.words(_rows[i].left(maxi(left, 0)), TALK + Vector2(0, i * ROW), PixelInk.LIGHT_BLUE)
		left -= _rows[i].length()
