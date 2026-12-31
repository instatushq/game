extends CanvasLayer

signal on_emotionally_triggering_event(event_type: EMOTIONALLY_TRIGGER_EVENT, health: float)

@export var score_for_complete_bar: int = 500
@export_range(0, 1.5) var healing_animation_length_seconds: float = 1.5
@onready var HUD_MAIN_CONTAINER: AnimatedTextureRect = $HUDUI
@onready var HUD_HEALTH_CONTAINER: AnimatedTextureRect = $HUDHEALTH
@onready var health_label: Label = $HUDUI/Health/HealthContainer/HealthLabel
@onready var health_hud_label: Label = $HUDHEALTH/HealthContainer/HealthLabel
@onready var health_bar_color_rects_container: VBoxContainer = $HUDUI/Bars
@onready var health_hud_bar_color_rects_container: VBoxContainer = $HUDHEALTH/Bars
@onready var health_arrows: Label = $HUDUI/Health/Arrows
@onready var systems_label: Label = $HUDUI/Systems
@onready var systems_label_font_size: int = systems_label.label_settings.font_size
var game_manager: GameManager:
	get: return %GameManager
@onready var ship_node: InternalShip = %InternalShip
@onready var ship: ShipHealth = %InternalShip/Health
var issues: Issues:
	get: return %InternalShip/Issues
@onready var health_hud_bars: Array[ColorRect] = []
@onready var panel: ShipPanel = $HUDUI/Panel
@onready var emotion_sprite: AnimatedTextureRect = $HUDUI/Emotion
@onready var signs: Signs = $Signs
@onready var vhs: TextureRect = $VHS
@onready var key_badge: KeyBadge = $KeyBadge
@onready var pause_board: PauseBoard = $PauseBoard
@onready var vhs_effect: AnimationPlayer = $VHS/NoiseAnimation
@onready var speech_bubble_sound: AudioStreamPlayer = $E_N_Stat

@onready var healing_glow_big: TextureRect = $HUDUI/HPIncrease
@onready var healing_glow_small: TextureRect = $HUDHEALTH/HPIncrease
@onready var healing_particles_big: CPUParticles2D = $HUDUI/HealthIncrease
@onready var healing_particles_small: CPUParticles2D = $HUDHEALTH/HealthIncrease

@onready var damage_glow_big: TextureRect = $HUDUI/HPDecrease
@onready var damage_glow_small: TextureRect = $HUDHEALTH/HPDecrease
@onready var damage_particles_big: CPUParticles2D = $HUDUI/HealthDecrease
@onready var damage_particles_small: CPUParticles2D = $HUDHEALTH/HealthDecrease

var remove_healing_effect_timer: Timer
var remove_damage_effect_timer: Timer

var music_bus = AudioServer.get_bus_index("Music")
var sfx_bus = AudioServer.get_bus_index("Sound FX")
var music_bus_muted: bool = AudioServer.is_bus_mute(music_bus)
var sfx_bus_muted: bool = AudioServer.is_bus_mute(sfx_bus)
var is_force_mute: bool = true if music_bus_muted and sfx_bus_muted else false
var started_with_force_mute: bool = is_force_mute

var _described_issue: Issue = null
var _looks_low: bool = false
var _problems_word: String = "FOUND"
var _healing_tween: Tween
var _damage_tween: Tween

enum EMOTIONALLY_TRIGGER_EVENT {
	ISSUE_SPAWNED_RIGHT,
	ISSUE_SPAWNED_LEFT,
	ISSUE_SPAWNED_CENTER,
	SHIP_BREAKDOWN,
	SHIP_BOOTING_UP,
	ISSUE_FIXED
}

enum COMPUTER_EMOTION {
	DEFAULT,
	NERVOUS,
	SCARED,
	RELIEF
}

const EMOTION_ANIMATIONS: Dictionary = {
	COMPUTER_EMOTION.DEFAULT: "default",
	COMPUTER_EMOTION.NERVOUS: "nervous",
	COMPUTER_EMOTION.SCARED: "scared",
	COMPUTER_EMOTION.RELIEF: "relief"
}

const EMOTION_SOUND_PITCHES: Dictionary = {
	COMPUTER_EMOTION.DEFAULT: 1.0,
	COMPUTER_EMOTION.NERVOUS: 1.2,
	COMPUTER_EMOTION.SCARED: 1.4,
}

const SYSTEMS_TITLES = [
	{ "threshold": 75, "text": "All Systems\nOperational", "font_size_adjustment": 0 },
	{ "threshold": 50, "text": "All Systems\nDegraded", "font_size_adjustment": 0 },
	{ "threshold": 25, "text": "Systems\nPartially Outaged", "font_size_adjustment": -4 },
	{ "threshold": 0, "text": "Systems\nMajorly Outaged", "font_size_adjustment": -4 }
]

const BARS_COLORS = [
	{ "bars_count": 3, "color": Color("0a4ca0")},
	{ "bars_count": 4, "color": Color("2684ce")},
	{ "bars_count": 4, "color": Color("36b5f5")},
]

const SPAWN_EVENTS: Dictionary[StringName, EMOTIONALLY_TRIGGER_EVENT] = {
	&"Right": EMOTIONALLY_TRIGGER_EVENT.ISSUE_SPAWNED_RIGHT,
	&"Left": EMOTIONALLY_TRIGGER_EVENT.ISSUE_SPAWNED_LEFT,
	&"Center": EMOTIONALLY_TRIGGER_EVENT.ISSUE_SPAWNED_CENTER,
}

const LOW_METER := Color(2.4, 0.7, 0.7)
const LOW_WORDS := Color(4.0, 0.7, 0.55)
const LAST_LINE: String = "That was the last of the power. Good run."
const METER_SEE_THROUGH: float = 0.3
const IDLE_ANIMATIONS_LIST: Array[String] = ["default", "nervous", "scared"]
const EVENTS_LINKED_DIALOGS = []

func _ready():
	healing_particles_big.finished.connect(_on_healing_particles_finished)
	healing_particles_small.finished.connect(_on_healing_particles_finished)

	key_badge.is_muted = is_force_mute
	key_badge.tapped.connect(_on_key_tapped)
	_show_ship_keys()

	panel.finished_talking.connect(func() -> void: speech_bubble_sound.stop())

	ship_node.on_ship_breakdown.connect(func() -> void:
		if Calm.is_on:
			$VHS/GlitchNoise.play(0.0)
			return
		vhs_effect.play("HIGH")
		var time_to_play_audio: float = 1.0
		await get_tree().create_timer(time_to_play_audio).timeout
		$VHS/GlitchNoise.play(0.0)
		await get_tree().create_timer(vhs_effect.get_animation("HIGH").length - time_to_play_audio).timeout
		vhs_effect.play_backwards("HIGH")
	)
	ship_node.on_ship_reviving.connect(func() -> void: vhs_effect.play("LOW"))
	ship_node.on_ship_revived.connect(func() -> void: vhs_effect.play("LOW"))

	_update_systems_titles(100.0)
	if game_manager != null:
		game_manager.score_changed.connect(on_score_change)
	if ship != null:
		ship.on_health_change.connect(_on_health_change)

	emotion_sprite.on_animation_ending.connect(_on_emotion_animation_ending)

	_paint_bars(health_bar_color_rects_container)
	_paint_bars(health_hud_bar_color_rects_container)

	on_emotionally_triggering_event.connect(_play_emotion_triggering_animation)

	issues.on_issue_resolved.connect(func(_zone: IssueArea2D, _issue_instance: Issue) -> void:
		on_emotionally_triggering_event.emit(EMOTIONALLY_TRIGGER_EVENT.ISSUE_FIXED, ship.health)
	)

	issues.on_issue_generated.connect(func(zone: IssueArea2D, _issues_count: int) -> void:
		_problems_word = "FOUND"
		_update_systems_titles(ship.health)
		on_emotionally_triggering_event.emit(SPAWN_EVENTS[zone.name], ship.health)
	)

	issues.on_clear_issues.connect(func(_zone: IssueArea2D, _issues_left: bool) -> void:
		_problems_word = "LEFT"
		_update_systems_titles(ship.health)
	)

	issues.zone_body_entered.connect(_describe_problem)

	issues.on_issue_aborted.connect(_handle_unnatural_health_decrease)
	issues.on_issue_failed.connect(_handle_unnatural_health_decrease)
	issues.on_issue_segment_failed.connect(_handle_unnatural_health_decrease)

	vhs.visible = not Calm.is_on
	vhs_effect.play("LOW")
	game_manager.on_death.connect(_say_goodbye)
	game_manager.part_taken.connect(func(part: StringName) -> void:
		_portray_emotion(COMPUTER_EMOTION.RELIEF, "%s is in. Good pick!" % PartChoice.PARTS[part][0], false)
	)

	_portray_emotion(COMPUTER_EMOTION.DEFAULT, "Hi, I am E\u00a0N.Stat. Let's keep this ship up!")

	game_manager.on_solving_puzzle_changed.connect(func(is_solving_puzzle: bool) -> void:
		panel.streak = game_manager.streak
		_toggle_hud_health_visible(is_solving_puzzle)
		if not is_solving_puzzle:
			_show_ship_keys()
	)

	game_manager.on_open_issue.connect(func(issue: Issue) -> void:
		var keys: Array[StringName] = [&"q"]
		keys.append_array(issue.keys)
		keys.append_array([&"esc", &"sound"])
		key_badge.show_keys(keys)
	)

	_toggle_hud_health_visible(false)

	remove_healing_effect_timer = Timer.new()
	remove_healing_effect_timer.wait_time = 0.6
	remove_healing_effect_timer.one_shot = true
	remove_healing_effect_timer.timeout.connect(_remove_healing_effect)
	add_child(remove_healing_effect_timer)

	remove_damage_effect_timer = Timer.new()
	remove_damage_effect_timer.wait_time = 0.6
	remove_damage_effect_timer.one_shot = true
	remove_damage_effect_timer.timeout.connect(_remove_damage_effect)
	add_child(remove_damage_effect_timer)

func _paint_bars(bars: VBoxContainer) -> void:
	var colors: Array[Color] = []
	for band in BARS_COLORS:
		for i in band.bars_count + 1:
			colors.append(band.color)
	for i in bars.get_child_count():
		bars.get_child(i).color = colors[mini(i, colors.size() - 1)]

func _show_low_power(is_low: bool) -> void:
	_looks_low = is_low
	HUD_HEALTH_CONTAINER.self_modulate = LOW_METER if is_low else Color.WHITE
	health_hud_label.get_parent().modulate = LOW_WORDS if is_low else Color.WHITE
	if not is_low:
		_paint_bars(health_hud_bar_color_rects_container)
		return
	for bar in health_hud_bar_color_rects_container.get_children():
		bar.color = PixelInk.RED

func _on_healing_particles_finished() -> void:
	if remove_healing_effect_timer.is_stopped() or remove_healing_effect_timer.paused:
		healing_particles_big.emitting = false
		healing_particles_small.emitting = false
	else:
		healing_particles_big.emitting = true
		healing_particles_small.emitting = true
		
func _show_ship_keys() -> void:
	key_badge.show_keys([&"e", &"wasd", &"mouse", &"esc", &"sound"])

func _on_key_tapped(key: StringName) -> void:
	if key == &"sound":
		_toggle_mute()
	elif key == &"esc":
		pause_board.stop()
	elif game_manager.opened_issue != null:
		game_manager.opened_issue.toggle_leaving()

func _toggle_hud_health_visible(viewed: bool) -> void:
	HUD_MAIN_CONTAINER.visible = not viewed
	HUD_HEALTH_CONTAINER.visible = viewed

func _physics_process(delta: float) -> void:
	var is_covering := game_manager.opened_issue != null and game_manager.opened_issue.is_under_meter
	HUD_HEALTH_CONTAINER.modulate.a = move_toward(HUD_HEALTH_CONTAINER.modulate.a, METER_SEE_THROUGH if is_covering else 1.0, delta * 4.0)
	if signs.is_power_low() != _looks_low:
		_show_low_power(not _looks_low)

func _on_health_change(old_health: float, new_health: float) -> void:
	if new_health > old_health:
		_handle_health_increase(new_health - old_health)
	
	_update_systems_titles(new_health)
	if emotion_sprite._current_animation in IDLE_ANIMATIONS_LIST:
		_play_emotion_idle_animation(new_health)

	if old_health != new_health:
		health_arrows.rotation_degrees = 270 if new_health > old_health else 90
	
	var color_rects = health_bar_color_rects_container.get_children()
	var health_hud_color_rects = health_hud_bar_color_rects_container.get_children()
	health_label.text = str(ceili(new_health))
	health_hud_label.text = str(ceili(new_health))
	var percent_per_bar: float = 100.0 / health_bar_color_rects_container.get_child_count()

	for i in range(color_rects.size()):
		if new_health < percent_per_bar * (i + 1):
			var current_bar_index = color_rects.size() - i - 1
			if current_bar_index == color_rects.size() - 1:
				color_rects[current_bar_index].visible = new_health > 0
				health_hud_color_rects[current_bar_index].visible = new_health > 0
			else:
				color_rects[current_bar_index].visible = false
				health_hud_color_rects[current_bar_index].visible = false
		else:
			color_rects[color_rects.size() - i - 1].visible = true
			health_hud_color_rects[color_rects.size() - i - 1].visible = true

func _handle_health_increase(_increase_amount: float) -> void:
	if not remove_damage_effect_timer.is_stopped() and not remove_damage_effect_timer.paused:
		remove_damage_effect_timer.stop()
		remove_damage_effect_timer.timeout.emit()

	remove_healing_effect_timer.start(healing_animation_length_seconds)
	
	# Stop existing tween if it's running
	if _healing_tween and _healing_tween.is_valid():
		_healing_tween.kill()
	
	# Create new tween
	_healing_tween = create_tween()
	_healing_tween.set_parallel(false)  # Set to sequential for proper timing
	
	healing_particles_big.emitting = true
	healing_particles_small.emitting = true
	
	_healing_tween.tween_property(healing_glow_big, "modulate:a", 1.0, 0.2)
	_healing_tween.tween_property(healing_glow_small, "modulate:a", 1.0, 0.2)

func _handle_unnatural_health_decrease(_zone: IssueArea2D, _issue_instance: Issue) -> void:
	if not remove_healing_effect_timer.is_stopped() and not remove_healing_effect_timer.paused:
		remove_healing_effect_timer.stop()
		remove_healing_effect_timer.timeout.emit()

	remove_damage_effect_timer.start(healing_animation_length_seconds)
	
	# Stop existing tween if it's running
	if _damage_tween and _damage_tween.is_valid():
		_damage_tween.kill()
	
	# Create new tween
	_damage_tween = create_tween()
	_damage_tween.set_parallel(false)  # Set to sequential for proper timing
	
	damage_particles_big.emitting = true
	damage_particles_small.emitting = true
	
	_damage_tween.tween_property(damage_glow_big, "modulate:a", 1.0, 0.2)
	_damage_tween.tween_property(damage_glow_small, "modulate:a", 1.0, 0.2)

func _remove_healing_effect() -> void:
	if _healing_tween and _healing_tween.is_valid():
		_healing_tween.kill()
	
	_healing_tween = create_tween()
	_healing_tween.set_parallel(false)
	_healing_tween.tween_property(healing_glow_big, "modulate:a", 0.0, 0.2)
	_healing_tween.tween_property(healing_glow_small, "modulate:a", 0.0, 0.2)


	healing_particles_big.emitting = false
	healing_particles_small.emitting = false

func _remove_damage_effect() -> void:
	if _damage_tween and _damage_tween.is_valid():
		_damage_tween.kill()
	
	_damage_tween = create_tween()
	_damage_tween.set_parallel(false)
	_damage_tween.tween_property(damage_glow_big, "modulate:a", 0.0, 0.2)
	_damage_tween.tween_property(damage_glow_small, "modulate:a", 0.0, 0.2)

	damage_particles_big.emitting = false
	damage_particles_small.emitting = false

func _describe_problem(zone: IssueArea2D, _body: Node2D) -> void:
	var issue := issues.issue_in(zone)
	if issue == null or issue == _described_issue:
		return
	_described_issue = issue
	var line := "%d seconds, but it pays %d%% power." if issue.seconds >= 45 else "Only %d seconds, for %d%% power."
	if not issue.has_time_limit:
		line = "About %d seconds, for %d%% power."
	if issue.is_hard:
		line = "This one is hard, but it pays double."
		_portray_emotion(COMPUTER_EMOTION.NERVOUS, line, false)
		return
	_portray_emotion(COMPUTER_EMOTION.DEFAULT, line % [issue.seconds, issue.power], false)

func _update_systems_titles(new_health: float) -> void:
	var problems := issues.current_issues.size()
	if problems > 0:
		systems_label.text = "%s\n%s" % [Issue.count_of(problems, "PROBLEM"), _problems_word]
		systems_label.label_settings.font_size = systems_label_font_size
		return
	for title in SYSTEMS_TITLES:
		if new_health > title.threshold:
			systems_label.text = title.text
			systems_label.label_settings.font_size = systems_label_font_size + title.font_size_adjustment
			break

func _say_goodbye() -> void:
	panel.say(LAST_LINE)
	emotion_sprite.play("scared")

func _portray_emotion(emotion: COMPUTER_EMOTION, dialog: String, display_animation: bool = true) -> void:
	if game_manager.is_dead_already:
		return
	if emotion in EMOTION_SOUND_PITCHES:
		speech_bubble_sound.pitch_scale = EMOTION_SOUND_PITCHES[emotion]
	
	speech_bubble_sound.play(0.1)

	panel.say(dialog)
	if display_animation: emotion_sprite.play(EMOTION_ANIMATIONS[emotion])

func on_score_change(old_score: int, new_score: int) -> void:
	panel.score = new_score
	panel.streak = game_manager.streak
	if new_score % score_for_complete_bar < old_score % score_for_complete_bar:
		panel.flash_score()

func _play_emotion_idle_animation(health: float) -> void:
	if health <= 30:
		if emotion_sprite._current_animation != "scared":
			emotion_sprite.play("scared")
			_portray_emotion(COMPUTER_EMOTION.SCARED, SCARED_DIALOGS.pick_random(), false)
	elif health <= 60:
		if emotion_sprite._current_animation != "nervous":
			emotion_sprite.play("nervous")
			_portray_emotion(COMPUTER_EMOTION.DEFAULT, NERVOUS_DIALOGS.pick_random(), false)
	else:
		if emotion_sprite._current_animation != "default":
			emotion_sprite.play("default")

func _on_emotion_animation_ending(animation_name: String) -> void:
	if animation_name in IDLE_ANIMATIONS_LIST: return
	_play_emotion_idle_animation(ship.health)

func _play_emotion_triggering_animation(event_type: EMOTIONALLY_TRIGGER_EVENT, _health: float) -> void:
	if event_type == EMOTIONALLY_TRIGGER_EVENT.ISSUE_FIXED:
		_portray_emotion(COMPUTER_EMOTION.RELIEF, _fixed_line())
		emotion_sprite.play("relief")
	elif event_type == EMOTIONALLY_TRIGGER_EVENT.ISSUE_SPAWNED_RIGHT:
		_portray_emotion(COMPUTER_EMOTION.NERVOUS, _problem_line())
		emotion_sprite.play("issue_right")
	elif event_type == EMOTIONALLY_TRIGGER_EVENT.ISSUE_SPAWNED_LEFT:
		_portray_emotion(COMPUTER_EMOTION.NERVOUS, _problem_line())
		emotion_sprite.play("issue_left")
	elif event_type == EMOTIONALLY_TRIGGER_EVENT.ISSUE_SPAWNED_CENTER:
		_portray_emotion(COMPUTER_EMOTION.NERVOUS, _problem_line())

func _problem_line() -> String:
	if issues.has_only_first_problem():
		return "A small one first. Go fix the computer."
	if issues.current_issues.size() == Issues.MOST_AT_ONCE:
		return "Three things broke! Which one first?"
	return ISSUE_SPAWNED_DIALOGS.pick_random()

func _fixed_line() -> String:
	if game_manager.streak == 0:
		return "That was rough, but it works again."
	if game_manager.streak == 3:
		return "Three in a row! Nice work."
	if game_manager.streak > 3:
		return "%d in a row! Nice work." % game_manager.streak
	return ISSUE_FIXED_DIALOGS.pick_random()

const ISSUE_FIXED_DIALOGS = [
	"Fixed! Keep going, don't stop now.",
	"Phew, that was close!",
	"That was fast. You are a pro!",
	"Houston, we had a problem. All good now!",
	"All green again. I love green.",
	"Nice. I will write the postmortem."
]

const NERVOUS_DIALOGS = [
	"I'm nervous, I'm nervous!",
	"Something broke and it was not me.",
	"Is it getting dark in here?"
]

const SCARED_DIALOGS = [
	"We're at risk here, move faster!",
	"I'm scared, I'm scared!",
	"I can't feel my servers!"
]

const ISSUE_SPAWNED_DIALOGS = [
	"Houston, we have a problem!",
	"I found a problem. Head there, quick!",
	"The systems are down! Fix it!",
	"Somebody deployed on a Friday.",
	"Strange. It worked on my machine."
]

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("mute"):
		_toggle_mute()

func _toggle_mute() -> void:
	is_force_mute = not is_force_mute
	AudioServer.set_bus_mute(music_bus, is_force_mute or (music_bus_muted and not started_with_force_mute))
	AudioServer.set_bus_mute(sfx_bus, is_force_mute or (sfx_bus_muted and not started_with_force_mute))
	key_badge.is_muted = is_force_mute

enum VHS_EFFECT_INTENSITY {
	LOW,
	MEDIUM,
	HIGH
}
