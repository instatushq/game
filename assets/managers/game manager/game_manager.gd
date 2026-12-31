extends Node2D

class_name GameManager

signal on_death
var is_dead_already: bool = false

enum Player {
	ASTRONAUT
}

@onready var ship_health: ShipHealth = %InternalShip/Health
@onready var internal_ship: InternalShip = %InternalShip
@onready var astronaut: Astronaut = %Astronaut
@onready var camera: Camera = %Camera
@onready var timer: Timer = $ScoreTimer
@onready var screen_transition: TransitionScreen = %"Transition Screen"

@export var post_processing: PostProcessing = null
@export var current_player: Player = Player.ASTRONAUT
@export var increase_difficulty_each_game: int = 2

signal score_changed(old_value: int, new_value: int)
signal current_player_changed(new_current_player: Player)
signal on_solving_puzzle_changed(is_solving_puzzle: bool)
signal on_open_issue(issue: Issue)
signal on_close_issue(issue: Issue)
signal part_taken(part: StringName)

const GOOD_XP: int = 300
const ROUGH_XP: int = 50
const TOP_STREAK: int = 5
const MINI_GAME_DRAIN: float = 0.5
const DRAIN_PER_FIX: float = 0.12
const HULL_SAVING: float = 0.8
const RUSH_TIME: float = 10.0
const LAST_LIGHT_TIME: float = 4.2


@export_range(0, 100) var meteor_herd_chance: float = 80.0
var meteor_herd_buffered_for_puzzle: bool = false
var is_meteor_herd_active: bool = false

@export var score: int = 0
@export var score_increment_amount: int = 1
@export var play_music: bool = false
@onready var music: AudioStreamPlayer = Music
@onready var game_track: GameTrack = Music.get_node("GameTrack")
@onready var launch_sound: LaunchSound = Music.get_node("Launch")
@onready var astronaut_voice: AstronautVoice = Music.get_node("AstronautVoice")
@onready var game_stats: GameStats = Stats
@onready var transition_screen: TransitionScreen = %"Transition Screen"
@onready var difficulty_manager: DifficultyOrganizer = DifficultyManager
var last_mouse_position: Vector2 = Vector2.ZERO
var timepassed: int = 0
var is_solving_puzzle: bool = false
var opened_issue: Issue = null
var streak: int = 0
var fixes: int = 0
var parts: Array[StringName] = []
var is_choosing_part: bool = false
var last_is_solving_puzzle: bool = is_solving_puzzle
var music_bus_index: int = AudioServer.get_bus_index("Music")
@onready var death_timer: Timer = Timer.new()

func _ready() -> void:
	game_stats.start_run()
	difficulty_manager.set_difficulty(DifficultyOrganizer.DIFFICULTY.EASY)
	add_child(death_timer)
	death_timer.one_shot = true
	death_timer.wait_time = LAST_LIGHT_TIME
	ship_health.on_health_change.connect(_on_readings_change)
	on_death.connect(_on_astronaut_death)
	internal_ship.on_ship_breakdown.connect(_on_ship_breakdown)
	death_timer.timeout.connect(func(): 
		_switch_to_game_over()
		death_timer.queue_free()
	)
	music.get_node("LateStream").play()
	if not play_music:
		AudioServer.set_bus_mute(music_bus_index, true)

	on_open_issue.connect(_on_open_issue)
	on_close_issue.connect(_on_close_issue)

func has_part(part: StringName) -> bool:
	return part in parts

func take_part(part: StringName) -> void:
	parts.append(part)
	is_choosing_part = false
	part_taken.emit(part)

func is_power_waiting() -> bool:
	if is_choosing_part:
		return true
	return opened_issue != null and (opened_issue.is_waiting or opened_issue.is_finished)

func xp_for(issue: Issue) -> int:
	var fixed := GOOD_XP * mini(streak + 1, TOP_STREAK) if issue.did_well else ROUGH_XP
	return (fixed * 2 if issue.pays_double() else fixed) + issue.skill

func reward_fix(issue: Issue) -> int:
	var xp := xp_for(issue)
	streak = streak + 1 if issue.did_well else 0
	fixes += 1
	increaseScore(xp)
	return xp

func _on_open_issue(issue: Issue) -> void:
	opened_issue = issue
	issue.is_rushed = has_part(PartChoice.RUSH) and issue.age() <= RUSH_TIME
	game_track.open(issue.track)
	launch_sound.count_down(issue)
	issue.issue_started.connect(game_track.click)
	issue.issue_segment_failed.connect(astronaut_voice.say.bind(&"hurt"))
	issue.bonus_won.connect(astronaut_voice.say.bind(&"bonus"))
	issue.issue_finished.connect(func(well: bool) -> void: astronaut_voice.say(&"win" if well else &"lose"))
	if issue.hide_vignette:
		post_processing.toggle_vignette(false)

func _on_close_issue(issue: Issue) -> void:
	opened_issue = null
	if issue.is_finished and issue.did_well:
		game_track.come_home()
	else:
		game_track.finish()
	post_processing.toggle_vignette(true)

func _exit_tree() -> void:
	game_stats.finish_run()
	game_track.finish_now()

func _on_score_timer_timeout() -> void:
	if not Later.are_mini_games_ready() or is_power_waiting() or is_dead_already: return
	increaseScore()

func increaseScore(amount: int = score_increment_amount):
	var currentScore: int = score
	score = currentScore + amount
	game_stats.current_score = score
	score_changed.emit(currentScore, score)

func _process(delta: float) -> void:
	if Later.are_mini_games_ready() and not is_power_waiting() and not is_dead_already:
		game_stats.follow_time(delta)
	if is_solving_puzzle != last_is_solving_puzzle:
		on_solving_puzzle_changed.emit(is_solving_puzzle)
		last_is_solving_puzzle = is_solving_puzzle
		
	timepassed += 1
	if timepassed == 2:
		_switch_to_astronaut()
		current_player_changed.emit(current_player)
		timer.start()

# func _input(event: InputEvent) -> void:
# 	if event is InputEventKey and event.pressed and event.keycode == KEY_N:
# 		on_death.emit()

func _switch_to_astronaut() -> void:
	last_mouse_position = get_viewport().get_mouse_position()
	current_player = Player.ASTRONAUT
	astronaut.toggle_control(true)
	camera.focus_astronaut()
	var viewport_center = get_viewport_rect().size / 2
	Input.warp_mouse(viewport_center)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _on_ship_damage_timer_timeout() -> void:
	if not Later.are_mini_games_ready() or is_power_waiting() or is_dead_already: return
	var loss := randf_range(2, 4) * (1.0 + fixes * DRAIN_PER_FIX) * pow(HULL_SAVING, parts.count(PartChoice.HULL))
	ship_health.decrease_health(loss * MINI_GAME_DRAIN if is_solving_puzzle else loss)

func _on_readings_change(_old_value: float, new_value: float) -> void:
	if is_dead_already and new_value > 0:
		death_timer.stop()
		is_dead_already = false
		if opened_issue != null:
			game_track.start(opened_issue.track)

	if new_value <= 0 and not is_dead_already:
		is_dead_already = true
		on_death.emit()

func _switch_to_game_over() -> void:
	screen_transition.transition(func():
		get_tree().change_scene_to_file("res://assets/game over/ending.tscn")
	,TransitionScreen.TransitionPoint.MIDDLE)

func _on_ship_breakdown() -> void:
	if not is_dead_already:
		astronaut_voice.say(&"worry")

func _on_astronaut_death() -> void:
	game_stats.ask_for_place()
	astronaut_voice.say(&"worry")
	game_track.finish()
	death_timer.start()
