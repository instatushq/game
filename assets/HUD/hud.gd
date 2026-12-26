extends CanvasLayer

signal score_cycle_completed
signal on_emotionally_triggering_event(event_type: EMOTIONALLY_TRIGGER_EVENT, health: float)

@export var score_for_complete_bar: int = 500
@export var xp_score_color_flash: Color = Color.WHITE
@export var mouse_controls: SpriteFrames
@export_range(0, 1.5) var healing_animation_length_seconds: float = 1.5
@onready var HUD_MAIN_CONTAINER: AnimatedTextureRect = $HUDUI
@onready var HUD_HEALTH_CONTAINER: AnimatedTextureRect = $HUDHEALTH
@onready var score_xp_bar: ColorRect = $HUDUI/XP/BarContainer/Bar
@onready var health_label: Label = $HUDUI/Health/HealthContainer/HealthLabel
@onready var health_hud_label: Label = $HUDHEALTH/HealthContainer/HealthLabel
@onready var health_bar_color_rects_container: VBoxContainer = $HUDUI/Bars
@onready var health_hud_bar_color_rects_container: VBoxContainer = $HUDHEALTH/Bars
@onready var health_arrows: Label = $HUDUI/Health/Arrows
@onready var systems_label: Label = $HUDUI/Systems
@onready var systems_label_font_size: int = systems_label.label_settings.font_size
@onready var score_label: Label = $HUDUI/XP/Score
@onready var score_label_original_color: Color = score_label.label_settings.font_color
var game_manager: GameManager:
	get: return %GameManager
@onready var ship_node: InternalShip = %InternalShip
@onready var ship: ShipHealth = %InternalShip/Health
var issues: Issues:
	get: return %InternalShip/Issues
@onready var health_hud_bars: Array[ColorRect] = []
@onready var dialog_box: DialogBox = $HUDUI/DialogBox
@onready var time_label: Label = $HUDUI/DialogBox/Clock
@onready var emotion_sprite: AnimatedTextureRect = $HUDUI/Emotion
@onready var controls_animated_texture: AnimatedTextureRect = $Controls
@onready var controls_issue_animated_texture: AnimatedTextureRect = $ControlsIssue
@onready var keyboard_controls: SpriteFrames = controls_issue_animated_texture.sprites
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

var _freeze_score_to_nearest_cycle = false
var _described_issue: Issue = null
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

const IDLE_ANIMATIONS_LIST: Array[String] = ["default", "nervous", "scared"]
const EVENTS_LINKED_DIALOGS = []

func _ready():
	healing_particles_big.finished.connect(_on_healing_particles_finished)
	healing_particles_small.finished.connect(_on_healing_particles_finished)

	if is_force_mute:
		controls_animated_texture.play('muted')
		controls_issue_animated_texture.play('muted')

	dialog_box.dialog_finished.connect(func() -> void: speech_bubble_sound.stop())

	ship_node.on_ship_breakdown.connect(func() -> void: 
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
	score_cycle_completed.connect(_on_score_cycle_complete)
	if game_manager != null:
		game_manager.score_changed.connect(on_score_change)
	if ship != null:
		ship.on_health_change.connect(_on_health_change)

	emotion_sprite.on_animation_ending.connect(_on_emotion_animation_ending)

	var current_bars_count: int = 0
	var current_colors_index: int = 0
	var current_color: Color = BARS_COLORS[0].color

	for i in range(health_bar_color_rects_container.get_child_count()):
		health_bar_color_rects_container.get_children()[i].color = current_color
		health_hud_bar_color_rects_container.get_children()[i].color = current_color
		current_bars_count += 1
		if current_bars_count > BARS_COLORS[current_colors_index].bars_count:
			current_bars_count = 0
			current_colors_index += 1
			current_color = BARS_COLORS[current_colors_index].color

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

	vhs_effect.play("LOW")

	_portray_emotion(COMPUTER_EMOTION.DEFAULT, "My name is E N.Stat.\nI will assist you in fixing the ship!")

	game_manager.on_solving_puzzle_changed.connect(func(is_solving_puzzle: bool) -> void:
		_toggle_hud_health_visible(is_solving_puzzle)
		_toggle_controls_issue_visible(is_solving_puzzle)
	)

	game_manager.on_open_issue.connect(func(issue: Issue) -> void:
		controls_issue_animated_texture.sprites = mouse_controls if issue.uses_mouse else keyboard_controls
		controls_issue_animated_texture.play('muted' if is_force_mute else 'audible')
	)

	_toggle_hud_health_visible(false)
	_toggle_controls_issue_visible(false)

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

func _on_healing_particles_finished() -> void:
	if remove_healing_effect_timer.is_stopped() or remove_healing_effect_timer.paused:
		healing_particles_big.emitting = false
		healing_particles_small.emitting = false
	else:
		healing_particles_big.emitting = true
		healing_particles_small.emitting = true
		
func _toggle_controls_issue_visible(viewed: bool) -> void:
	controls_animated_texture.visible = not viewed
	controls_issue_animated_texture.visible = viewed

func _toggle_hud_health_visible(viewed: bool) -> void:
	HUD_MAIN_CONTAINER.visible = not viewed
	HUD_HEALTH_CONTAINER.visible = viewed

func _physics_process(_delta: float) -> void:
	var time_dict = Time.get_datetime_dict_from_system()
	var hour = time_dict.hour % 12
	if hour == 0:
		hour = 12
	time_label.text = str(hour) + ":" + str(time_dict.minute).pad_zeros(2) + " " + ("AM" if time_dict.hour < 12 else "PM")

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

func _portray_emotion(emotion: COMPUTER_EMOTION, dialog: String, display_animation: bool = true) -> void:
	if emotion in EMOTION_SOUND_PITCHES:
		speech_bubble_sound.pitch_scale = EMOTION_SOUND_PITCHES[emotion]
	
	speech_bubble_sound.play(0.1)

	dialog_box.speak_words(dialog, "E N.Stat", 0.03, 7)
	if display_animation: emotion_sprite.play(EMOTION_ANIMATIONS[emotion])

func on_score_change(old_score: int, new_score: int):
	if not _freeze_score_to_nearest_cycle:
		score_label.text = str(new_score)
	else:
		var nearest_cycle = round(float(new_score) / float(score_for_complete_bar)) * score_for_complete_bar
		score_label.text = str(int(nearest_cycle))

	var remainder = fmod(new_score, score_for_complete_bar)
	var completion_percentage = remainder / score_for_complete_bar
	score_xp_bar.scale.x = completion_percentage
	
	if remainder < old_score % score_for_complete_bar:
		score_cycle_completed.emit()

func _on_score_cycle_complete() -> void:
	_freeze_score_to_nearest_cycle = true

	for i in range(3):
		score_label.label_settings.font_color = xp_score_color_flash
		await get_tree().create_timer(0.2).timeout
		score_label.label_settings.font_color = score_label_original_color
		await get_tree().create_timer(0.2).timeout

	_freeze_score_to_nearest_cycle = false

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
	"This is not the time to be dead in space! Keep going!",
	"Phew, that was close! Let's hope it's not going to happen again.",
	"Dang, You fixed this one instantly! You are a PRO!",
	"Houston, We HAD a problem. All good now!"
]

const NERVOUS_DIALOGS = [
	"I'm nervous, I'm nervous, I'm nervous!",
	"Some things are broken and it was not me"
]

const SCARED_DIALOGS = [
	"We're at risk here move faster!",
	"I'm scared, I'm scared, I'm scared!",
]

const ISSUE_SPAWNED_DIALOGS = [
	"Houston, we have a problem!",
	"I Discovered a problem on the ship, Head there quick!",
	"THE SYSTEMS ARE DOWN! FIX IT!"
]

func _on_mute_button_pressed() -> void:
	_toggle_audible_animation()

func _input(event: InputEvent) -> void:	
	if event.is_action_pressed("mute"):
		_toggle_audible_animation()

func _toggle_audible_animation() -> void:
	if is_force_mute:
		controls_animated_texture.play('audible')
		controls_issue_animated_texture.play('audible')
		AudioServer.set_bus_mute(music_bus, false if started_with_force_mute else music_bus_muted)
		AudioServer.set_bus_mute(sfx_bus, false if started_with_force_mute else sfx_bus_muted)
		is_force_mute = false
	else:
		controls_animated_texture.play('muted')
		controls_issue_animated_texture.play('muted')
		AudioServer.set_bus_mute(music_bus, true)
		AudioServer.set_bus_mute(sfx_bus, true)
		is_force_mute = true

enum VHS_EFFECT_INTENSITY {
	LOW,
	MEDIUM,
	HIGH
}
