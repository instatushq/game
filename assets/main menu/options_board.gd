class_name OptionsBoard extends Control

## A sign with the switches for music, sound effects and a calm picture.

signal closed
signal switched

const BOARD := Vector2(236, 142)
const TOP: float = 60.0
const MARGIN: float = 20.0
const ROW_TALL: float = 28.0
const FIRST_ROW: float = 46.0
const SWITCH := Vector2(28, 13)
const SWITCH_OFF := Color("26306c")
const NAMES: Array[String] = ["Music", "Sound effects", "Calm picture"]
const CALM_WORDS: String = "No shaking and no flashing"
const BUSES: Array[StringName] = [&"Music", &"Sound FX"]
const CLOSE_KEY: String = "Esc"

var _rows: Array[InkButton] = []
var _close := InkButton.new()

func _ready() -> void:
	visible = false
	for i in NAMES.size():
		var row := InkButton.new()
		row.pressed.connect(_switch.bind(i))
		add_child(row)
		_rows.append(row)
	for i in _rows.size():
		_keep_focus_inside(i)
	_close.pressed.connect(close)
	_close.focus_mode = Control.FOCUS_NONE
	add_child(_close)

func _keep_focus_inside(index: int) -> void:
	var row := _rows[index]
	var above := row.get_path_to(_rows[index - 1])
	var below := row.get_path_to(_rows[(index + 1) % _rows.size()])
	row.focus_neighbor_top = above
	row.focus_previous = above
	row.focus_neighbor_bottom = below
	row.focus_next = below
	row.focus_neighbor_left = NodePath(".")
	row.focus_neighbor_right = NodePath(".")

func open() -> void:
	_place()
	visible = true
	_rows[0].grab_focus()

func close() -> void:
	visible = false
	closed.emit()

func _process(_delta: float) -> void:
	if visible:
		_place()
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not _board().has_point(event.position / _unit()):
		close()

func _unit() -> float:
	return size.y / Signs.SCREEN_HEIGHT

func _board() -> Rect2:
	return Rect2(Vector2(roundf((size.x / _unit() - BOARD.x) / 2.0), TOP), BOARD)

func _place() -> void:
	var at := _board().position
	for i in _rows.size():
		_rows[i].put(Rect2(at + Vector2(MARGIN, FIRST_ROW + i * ROW_TALL), Vector2(BOARD.x - MARGIN * 2.0, ROW_TALL)), _unit())
	var key_wide := PixelInk.new(self, _unit()).key_width(CLOSE_KEY)
	_close.put(Rect2(at + Vector2(BOARD.x - MARGIN - key_wide, 14), Vector2(key_wide, PixelInk.KEY_TALL)), _unit())

func _is_on(index: int) -> bool:
	if index == BUSES.size():
		return Calm.is_on
	return not AudioServer.is_bus_mute(AudioServer.get_bus_index(BUSES[index]))

func _switch(index: int) -> void:
	if index == BUSES.size():
		Calm.is_on = not Calm.is_on
	else:
		AudioServer.set_bus_mute(AudioServer.get_bus_index(BUSES[index]), _is_on(index))
	switched.emit()

func _draw() -> void:
	var ink := PixelInk.new(self, _unit())
	var at := _board().position
	ink.slab(at, BOARD, true)
	ink.words("Options", at + Vector2(MARGIN, 28), Color.WHITE, 2.5)
	ink.key(CLOSE_KEY, _close.place.position, _close.is_hovered())
	for i in _rows.size():
		_draw_row(ink, i)
	ink.words(CALM_WORDS, _rows[-1].place.position + Vector2(0, 26), PixelInk.LAVENDER, 1.0)

func _draw_row(ink: PixelInk, index: int) -> void:
	var row := _rows[index].place
	var at := row.position + Vector2(row.size.x - SWITCH.x, 5)
	var is_on := _is_on(index)
	ink.words(NAMES[index], row.position + Vector2(0, 15), PixelInk.LIGHT_TEAL if _rows[index].is_lit() else Color.WHITE)
	ink.block(at, SWITCH, PixelInk.TEAL if is_on else SWITCH_OFF)
	ink.block(at + Vector2(16 if is_on else 2, 2), Vector2(10, 9), Color.WHITE)
