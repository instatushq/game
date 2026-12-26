class_name Issue extends Node2D

const ROUGH_POWER: int = 8
const RESULT_TIME: float = 1.7

@export var title: String = ""
@export var how_to: String = ""
@export var seconds: int = 45
@export var has_time_limit: bool = true
@export_range(0, 100) var power: int = 25
@export var shows_power_notes: bool = false
@export var track: String = ""

@export var default_visibility: bool = false
@export var spawn_position: Vector2 = Vector2(5000, 5000)
@export var hide_vignette: bool = false
@export var allow_abort: bool = true
@export var uses_mouse: bool = false
@export_range(-1, 10) var hp_revive_per_issue_segment: int = 2
@export_range(0, 10) var hp_loss_per_issue_segment_failed: int = 2
@export_range(0, 10) var max_issue_segment_count: int = 10

var abort_ui: PackedScene = preload("res://assets/issues/abort_ui.tscn")
@onready var abort_ui_instance: CanvasLayer = null
@onready var abort_loading_bar = null
@onready var custom_camera: Camera2D = null
@onready var canvas_layer: CanvasLayer = null
@onready var scene_root = get_tree().root.get_child(get_tree().root.get_children().size() - 1)
@onready var abort_timer: Timer = Timer.new()

#assigned on ready from issues.gd
var game_manager: GameManager = null

var main_camera: Camera2D = null
var is_open: bool = false
var is_waiting: bool = false
var is_finished: bool = false
var did_well: bool = true
var summary: String = ""
var result_place: Vector2 = Vector2.INF
var xp_won: int = 0
var draw_signs: Callable

signal issue_resolved
signal issue_opened
signal issue_closed
signal issue_failed
signal issue_aborted
signal issue_segment_success
signal issue_segment_failed
signal issue_noted(text: String, at: Vector2, color: Color, zoom: float, has_plus: bool)

func _find_camera2d(node: Node) -> Camera2D:
	if node is Camera2D:
		return node
	for child in node.get_children():
		var found = _find_camera2d(child)
		if found:
			return found
	return null

func _find_canvas_layer(node: Node) -> CanvasLayer:
	if node is CanvasLayer and not node is ParallaxBackground:
		return node
	for child in node.get_children():
		var found = _find_canvas_layer(child)
		if found:
			return found
	return null

func _ready() -> void:
	issue_resolved.connect(close_issue)
	issue_failed.connect(close_issue)
	issue_aborted.connect(abort_issue)
	abort_timer.timeout.connect(abort_issue)
	custom_camera = _find_camera2d(self)
	canvas_layer = _find_canvas_layer(self)
	if game_manager != null:
		main_camera = game_manager.camera
	
	if canvas_layer != null:
		canvas_layer.visible = default_visibility
	
	global_position = spawn_position
	visible = default_visibility
	
	abort_timer.one_shot = true
	add_child(abort_timer)

	abort_ui_instance = abort_ui.instantiate()
	add_child(abort_ui_instance)
	abort_ui_instance.visible = false
	abort_loading_bar = abort_ui_instance.get_node("Container/Background/BarBG2")
	abort_loading_bar.scale.x = 0
	
	# for testing bugs
	# open_issue()

func open_issue() -> void:
	is_open = true
	visible = true
	if custom_camera:
		custom_camera.make_current()
	if canvas_layer:
		canvas_layer.visible = true
	
	issue_opened.emit()

func close_issue() -> void:
	is_open = false
	if custom_camera and main_camera:
		main_camera.make_current()
	if canvas_layer:
		canvas_layer.visible = false

	issue_closed.emit()

func _input(event: InputEvent) -> void:
	if not allow_abort or not is_open or is_finished: return
	if event.is_action_pressed("abort"):
		if abort_timer.is_stopped() or abort_timer.paused:
			abort_timer.start(1.5)
			abort_ui_instance.visible = true
	elif event.is_action_released("abort"):
		abort_timer.stop()
		abort_loading_bar.scale.x = 0
		abort_ui_instance.visible = false

func _physics_process(_delta: float) -> void:
	if not abort_timer.paused and not abort_timer.is_stopped():
		var time_progress = clamp(1 - (abort_timer.time_left / abort_timer.wait_time), 0, 1)
		abort_loading_bar.scale.x = time_progress

func abort_issue() -> void:
	abort_ui_instance.visible = false
	if is_open:
		close_issue()
		issue_aborted.emit()

func on_issue_segment_success() -> void:
	issue_segment_success.emit()

func on_issue_segment_failed() -> void:
	issue_segment_failed.emit()

func earned_power() -> int:
	return power if did_well else ROUGH_POWER

func finish(well: bool, result: String) -> void:
	is_finished = true
	did_well = well
	summary = result
	abort_timer.stop()
	abort_ui_instance.visible = false

func finish_and_close(well: bool, result: String) -> void:
	if is_finished: return
	finish(well, result)
	await get_tree().create_timer(RESULT_TIME).timeout
	issue_resolved.emit()

func give_power(amount: int) -> void:
	hp_revive_per_issue_segment = amount
	on_issue_segment_success()

func take_power(amount: int) -> void:
	hp_loss_per_issue_segment_failed = amount
	on_issue_segment_failed()

func screen_place(item: CanvasItem, at: Vector2 = Vector2.ZERO) -> Vector2:
	return item.get_global_transform_with_canvas() * at * Signs.SCREEN_HEIGHT / get_viewport_rect().size.y

func time_text() -> String:
	return "%d sec" % seconds if has_time_limit else "~%d sec" % seconds

static func count_of(amount: int, one: String, many: String = one + "s") -> String:
	return "%d %s" % [amount, one if amount == 1 else many]
