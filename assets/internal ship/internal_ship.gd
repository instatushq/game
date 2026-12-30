class_name InternalShip extends Node2D

@onready var picture: ShipPicture = $Picture
@onready var broken_screens: Dictionary[StringName, Node2D] = {
	&"Right": $Picture/RightPC,
	&"Left": $Picture/LeftPC,
	&"Center": $Picture/CenterPC,
}
@onready var lit_ship: Sprite2D = $Picture/LitShip
@onready var issues: Issues = $Issues
@onready var ship_health: ShipHealth = %InternalShip/Health
@onready var game_manager: GameManager = %GameManager
@onready var alarm_sound: AudioStreamPlayer2D = $Alarm
@onready var engine_run: AudioStreamPlayer2D = $EngineRun
@onready var engine_running: AudioStreamPlayer2D = $EngineRunning
@onready var engine_fail: AudioStreamPlayer2D = $EngineFail
@onready var cosmetic_asteroids: VisualHerd = $"Visual Herd"
@onready var difficulty_manager: DifficultyOrganizer = DifficultyManager
var is_broken: bool = false
var looks_broken: bool = false
var is_changing: bool = false
@export var ship_major_outage_health_amount: int = 50

@onready var alarm_sound_volume: float = alarm_sound.volume_db
@onready var engine_run_volume: float = engine_run.volume_db
@onready var engine_running_volume: float = engine_running.volume_db
@onready var engine_fail_volume: float = engine_fail.volume_db

const LAST_LIGHTS: Array[float] = [0.72, 0.46, 0.24, 0.1]
const LAST_LIGHT_STEP: float = 0.55
var _going_out: Tween

signal on_ship_breakdown
signal on_ship_broken
signal on_ship_revived
signal on_ship_reviving

func _ready() -> void:
	engine_run.finished.connect(func(): engine_running.play(0.1))
	_do_engine_sound_transition(true)
	issues.on_issue_resolved.connect(_on_issue_resolved)
	issues.on_issue_segment_success.connect(_on_issue_segment_success)
	issues.on_issue_segment_failed.connect(_on_issue_segment_failed)
	issues.on_issue_aborted.connect(_on_issue_aborted)
	if game_manager != null:
		game_manager.on_close_issue.connect(_on_close_issue)
		game_manager.on_death.connect(_go_out)
		game_manager.game_track.came_home.connect(_welcome_back)
		game_manager.on_solving_puzzle_changed.connect(func(solving: bool) -> void:
			visible = not solving
			_toggle_ship_parts_sound(not solving)
		)
	if ship_health != null:
		ship_health.on_health_change.connect(_on_health_change)
	
	cosmetic_asteroids.on_asteroid_impacted.connect(_on_asteroid_impacted)

func _on_asteroid_impacted() -> void:
	if game_manager.is_solving_puzzle: return

	var shaking_duration: float = 0.1 if ship_health.health > ship_major_outage_health_amount else 0.4

	game_manager.post_processing.shake(true)
	await get_tree().create_timer(shaking_duration).timeout
	game_manager.post_processing.shake(false)

## The last screens go dark one step at a time. Power that still comes in brings them back.
func _go_out() -> void:
	_going_out = create_tween()
	for light in LAST_LIGHTS:
		_going_out.tween_interval(LAST_LIGHT_STEP)
		_going_out.tween_callback(func() -> void: modulate = Color(light, light, light))

func _come_back() -> void:
	_going_out.kill()
	_going_out = null
	modulate = Color.WHITE

func _show_broken_screens() -> void:
	for zone in issues.possible_zones:
		broken_screens[zone.name].visible = issues.issue_in(zone) != null

func _on_issue_resolved(_zone: IssueArea2D, issue_instance: Issue) -> void:
	ship_health.increase_health(issue_instance.earned_power())

func _on_issue_aborted(_zone: IssueArea2D, _issue_instance: Issue) -> void:
	ship_health.decrease_health(Issue.LEAVE_COST)

func _on_issue_segment_success(_zone: IssueArea2D, issue_instance: Issue) -> void:
	ship_health.increase_health(issue_instance.hp_revive_per_issue_segment)

func _on_issue_segment_failed(_zone: IssueArea2D, issue_instance: Issue) -> void:
	ship_health.decrease_health(issue_instance.hp_loss_per_issue_segment_failed)

func _on_picture_went_dark() -> void:
	is_changing = false
	lit_ship.visible = true
	on_ship_broken.emit()
	_match_health()

func _on_picture_lit_up() -> void:
	if not is_changing:
		return
	is_changing = false
	on_ship_revived.emit()
	_match_health()

func _on_game_manager_solving_puzzle_changed(_is_solving_puzzle: bool) -> void:
	_match_health()

func _on_issues_on_clear_issues(_zone: IssueArea2D, _issues_left: bool) -> void:
	_show_broken_screens()

func _on_issues_on_issue_generated(_zone: IssueArea2D, _issues_count: int) -> void:
	_show_broken_screens()

func _on_health_change(_old_health: int, new_health: int) -> void:
	if new_health > 0 and _going_out:
		_come_back()
	if new_health != ship_major_outage_health_amount:
		is_broken = new_health < ship_major_outage_health_amount
	_match_health()

## After a good fix the ship waits half dark, and lights up with the chord.
func _on_close_issue(issue: Issue) -> void:
	if issue.is_finished and issue.did_well and _is_steady():
		picture.lit = ShipPicture.WAITING_PARTS

func _welcome_back() -> void:
	if _is_steady():
		picture.light_up()

func _is_steady() -> bool:
	return not is_broken and not looks_broken and not is_changing

## Waits until you are back in the ship and the last change is over.
func _match_health() -> void:
	if is_broken == looks_broken or is_changing or game_manager.is_solving_puzzle:
		return
	is_changing = true
	looks_broken = is_broken
	_do_engine_sound_transition(not is_broken)
	if is_broken:
		picture.go_dark()
		on_ship_breakdown.emit()
		return
	lit_ship.visible = false
	picture.light_up()
	on_ship_reviving.emit()

func _do_engine_sound_transition(engine_state: bool) -> void:
	if engine_state:
		engine_run.play()
		alarm_sound.stop()
	else:
		engine_running.stop()
		engine_fail.play(0.1)
		alarm_sound.play()

func _toggle_ship_parts_sound(toggled: bool) -> void:
	if toggled:
		engine_run.volume_db = engine_run_volume
		alarm_sound.volume_db = alarm_sound_volume
		engine_running.volume_db = engine_running_volume
		engine_fail.volume_db = engine_fail_volume
	else:
		engine_run.volume_db = 0
		alarm_sound.volume_db = 0
		engine_running.volume_db = 0
		engine_fail.volume_db = 0
