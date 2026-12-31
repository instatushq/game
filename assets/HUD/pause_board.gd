class_name PauseBoard extends Control

## Esc stops the whole game, and Esc again goes on.

const BOARD := Vector2(208, 118)
const TOP: float = 112.0
const MARGIN: float = 20.0
const FIRST_ROW: float = 48.0
const ROW_TALL: float = 28.0
const NAMES: Array[String] = ["Keep playing", "Quit to menu"]
const KEY: String = "Esc"
const MENU: String = "res://assets/main menu/main menu.tscn"

@onready var game_manager: GameManager = owner.game_manager

var _rows: Array[InkButton] = []

func _ready() -> void:
	visible = false
	for action in [go_on, _quit]:
		var row := InkButton.new()
		row.pressed.connect(action)
		add_child(row)
		_rows.append(row)

func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if visible:
		go_on()
	else:
		stop()

func stop() -> void:
	if game_manager.is_dead_already:
		return
	get_tree().paused = true
	visible = true
	_place()
	_rows[0].grab_focus()

func go_on() -> void:
	visible = false
	get_tree().paused = false

func _quit() -> void:
	go_on()
	get_tree().change_scene_to_file(MENU)

func _process(_delta: float) -> void:
	if visible:
		_place()
		queue_redraw()

func _unit() -> float:
	return size.y / Signs.SCREEN_HEIGHT

func _corner() -> Vector2:
	return Vector2(roundf((size.x / _unit() - BOARD.x) / 2.0), TOP)

func _place() -> void:
	for i in _rows.size():
		_rows[i].put(Rect2(_corner() + Vector2(MARGIN, FIRST_ROW + i * ROW_TALL), Vector2(BOARD.x - MARGIN * 2.0, ROW_TALL)), _unit())

func _draw() -> void:
	var ink := PixelInk.new(self, _unit())
	var at := _corner()
	ink.block(Vector2.ZERO, Vector2(size.x / _unit(), Signs.SCREEN_HEIGHT), PartChoice.DIM)
	ink.slab(at, BOARD)
	ink.words("Paused", at + Vector2(MARGIN, 30), Color.WHITE, 2.5)
	ink.key(KEY, at + Vector2(BOARD.x - MARGIN - ink.key_width(KEY), 16))
	for i in _rows.size():
		ink.words(NAMES[i], _rows[i].place.position + Vector2(0, 17), PixelInk.LIGHT_TEAL if _rows[i].is_lit() else Color.WHITE)
