class_name Issue extends Node2D

const ROUGH_POWER: int = 8
const RESULT_TIME: float = 1.7
const LEAVE_TIME: float = 1.5
const LEAVE_COST: int = 5
const SKILL_PER_POWER: int = 5
const CLEAN_ROUND_SKILL: int = 100
const MOST_SKILL: int = 500

@export var title: String = ""
@export var how_to: String = ""
@export var cause: String = ""
@export var can_be_hard: bool = true
@export var seconds: int = 45
@export var has_time_limit: bool = true
@export_range(0, 100) var power: int = 25
@export var shows_power_notes: bool = false
@export var track: String = ""

@export var default_visibility: bool = false
@export var spawn_position: Vector2 = Vector2(5000, 5000)
@export var hide_vignette: bool = false
@export var allow_abort: bool = true
@export var keys: Array[StringName] = [&"wasd"]
@export_range(-1, 10) var hp_revive_per_issue_segment: int = 2
@export_range(0, 10) var hp_loss_per_issue_segment_failed: int = 2
@export_range(0, 10) var max_issue_segment_count: int = 10

@onready var custom_camera: Camera2D = null
@onready var canvas_layer: CanvasLayer = null
@onready var scene_root = get_tree().root.get_child(get_tree().root.get_children().size() - 1)

#assigned on ready from issues.gd
var game_manager: GameManager = null

var main_camera: Camera2D = null
var is_open: bool = false
var is_waiting: bool = false
var leaving_for: float = 0.0
var is_leaving_by_tap: bool = false
var is_under_meter: bool = false
var is_finished: bool = false
var did_well: bool = true
var summary: String = ""
var result_place: Vector2 = Vector2.INF
var xp_won: int = 0
var skill: int = 0
var had_mistake: bool = false
var is_hard: bool = false
var is_rushed: bool = false
var has_spent_fuse: bool = false
var born_at: int = Time.get_ticks_msec()
var is_best_round: bool = false
var finished_at: int = 0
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
	custom_camera = _find_camera2d(self)
	canvas_layer = _find_canvas_layer(self)
	if game_manager != null:
		main_camera = game_manager.camera
	
	if canvas_layer != null:
		canvas_layer.visible = default_visibility
	
	global_position = spawn_position
	visible = default_visibility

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

## Hold Q to leave, or tap it once in the corner. A second tap stays.
func toggle_leaving() -> void:
	is_leaving_by_tap = not is_leaving_by_tap

func _physics_process(delta: float) -> void:
	if not allow_abort or not is_open or is_finished:
		return
	if not is_leaving_by_tap and not Input.is_action_pressed("abort"):
		leaving_for = 0.0
		return
	leaving_for += delta
	if leaving_for >= LEAVE_TIME:
		abort_issue()

func abort_issue() -> void:
	if is_open:
		close_issue()
		issue_aborted.emit()

func on_issue_segment_success() -> void:
	skill += hp_revive_per_issue_segment * SKILL_PER_POWER
	issue_segment_success.emit()

func on_issue_segment_failed() -> void:
	had_mistake = true
	issue_segment_failed.emit()

## The hardest level, for twice the power and twice the XP.
func make_hard() -> void:
	is_hard = true
	power *= 2

func pays_double() -> bool:
	return is_hard or is_rushed

func age() -> float:
	return (Time.get_ticks_msec() - born_at) / 1000.0

func level() -> int:
	return DifficultyOrganizer.DIFFICULTY.INSANE if is_hard else DifficultyManager.current_difficulty

## A spare fuse takes the first mistake of every round.
func spend_fuse(at: Vector2) -> bool:
	if has_spent_fuse or game_manager == null or not game_manager.has_part(PartChoice.FUSE):
		return false
	has_spent_fuse = true
	issue_noted.emit("The fuse took it", at, PixelInk.GOLD, 1.5, false)
	return true

func earned_power() -> int:
	return power if did_well else ROUGH_POWER

func finish(well: bool, result: String) -> void:
	is_finished = true
	did_well = well
	summary = result
	leaving_for = 0.0
	finished_at = Time.get_ticks_msec()
	if did_well and not had_mistake:
		skill += CLEAN_ROUND_SKILL
	skill = clampi(skill, 0, MOST_SKILL)
	is_best_round = BestRounds.record(title, skill)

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
