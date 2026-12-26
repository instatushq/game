extends Node2D

const SCREEN_DIM: float = 0.7
const SCREEN_LIT: float = 0.25

@onready var transitions: TransitionScreen = $"Transition Screen"
@onready var start_game_button: Button = $"Ship/Control/Start Game"
@onready var leaderboard_button: Button = $"Ship/Control/Leaderboard"
@onready var options_button: Button = $Ship/Control/Node2D/Options
@onready var music_button: Button = $Ship/Control/Node2D/Music
@onready var sfx_button: Button = $Ship/Control/Node2D/SFX
@onready var start_game_screen: CanvasItem = $"Ship/Control/Start Game/ColorRect"
@onready var leaderboard_screen: CanvasItem = $Ship/Control/Leaderboard/TextureRect
@onready var options_screen: CanvasItem = $Ship/Control/Node2D/TextureRect
@onready var menu_astronaut: MenuAstronaut = $Astronaut
@onready var menu_hover_sound: AudioStreamPlayer = $MenuHover
@onready var menu_click_sound: AudioStreamPlayer = $MenuClick
@onready var start_game_sound: AudioStreamPlayer = $StartGame
@onready var ambience_global: MainMenuAmbience = Ambience
var menu_click_sound_offset: float = 0.05

var music_bus = AudioServer.get_bus_index("Music")
var sfx_bus = AudioServer.get_bus_index("Sound FX")

func _process(_delta: float) -> void:
	menu_astronaut.stand_away_from_mouse = not options_button.visible

func _ready() -> void:
	ambience_global.set_playing_track(true)
	transitions.on_transition_finish.connect(_switch_to_game)
	_light_screen(null)
	music_button.visible = false
	sfx_button.visible = false
	options_button.visible = true
	# Set up input handling for tab
	set_process_input(true)
	# Connect focus signals
	music_button.focus_entered.connect(_on_music_focus_entered)
	sfx_button.focus_entered.connect(_on_sfx_focus_entered)
	sfx_button.text = "SFX: " + ("On" if not AudioServer.is_bus_mute(sfx_bus) else "Off")
	music_button.text = "Music: " + ("On" if not AudioServer.is_bus_mute(music_bus) else "Off")

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_focus_next") and get_viewport().gui_get_focus_owner() == null:
		options_button.grab_focus()
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_focus_prev"):
		if get_viewport().gui_get_focus_owner() != null:
			get_viewport().gui_get_focus_owner().release_focus()
			# If we're in options menu, hide it and show options button
			if music_button.visible and sfx_button.visible:
				music_button.visible = false
				sfx_button.visible = false
				options_button.visible = true
				_light_screen(null)

func _on_click_start_game() -> void:
	transitions.transition(_switch_to_game, TransitionScreen.TransitionPoint.MIDDLE)
	start_game_sound.play()

func _on_click_options() -> void:
	options_button.visible = false
	music_button.visible = true
	sfx_button.visible = true
	music_button.grab_focus()
	_light_screen(options_screen)
	menu_click_sound.play(menu_click_sound_offset)

func _on_click_leaderboard() -> void:
	transitions.transition(_switch_to_leaderboard, TransitionScreen.TransitionPoint.MIDDLE)
	menu_click_sound.play(menu_click_sound_offset)

func _switch_to_game() -> void:
	ambience_global.set_playing_track(false)
	get_tree().change_scene_to_file("res://assets/main scene.tscn")
	
func _switch_to_leaderboard() -> void:
	get_tree().change_scene_to_file("res://assets/game over/leaderboard.tscn")

func _on_hover_start_game() -> void:
	menu_hover_sound.play(0.1)
	_light_screen(start_game_screen)
	start_game_button.grab_focus()
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
	if music_button.visible and sfx_button.visible:
		music_button.visible = false
		sfx_button.visible = false
		options_button.visible = true

func _on_hover_leaderboard() -> void:
	menu_hover_sound.play(0.1)
	_light_screen(leaderboard_screen)
	leaderboard_button.grab_focus()
	if music_button.visible and sfx_button.visible:
		music_button.visible = false
		sfx_button.visible = false
		options_button.visible = true

func _on_unhover_start_game() -> void:
	_light_screen(null)
	if get_viewport().gui_get_focus_owner() == start_game_button:
		start_game_button.release_focus()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _on_hover_options() -> void:
	menu_hover_sound.play(0.1)
	if not music_button.visible and not sfx_button.visible:
		_light_screen(options_screen)
		options_button.grab_focus()
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)

func _on_unhover_options() -> void:
	_light_screen(null)
	if get_viewport().gui_get_focus_owner() == options_button:
		options_button.release_focus()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _light_screen(lit: CanvasItem) -> void:
	for screen: CanvasItem in [start_game_screen, leaderboard_screen, options_screen]:
		screen.modulate.a = SCREEN_LIT if screen == lit else SCREEN_DIM

func _on_music_focus_entered() -> void:
	_light_screen(options_screen)

func _on_sfx_focus_entered() -> void:
	_light_screen(options_screen)

func _on_music_pressed() -> void:
	AudioServer.set_bus_mute(music_bus, not AudioServer.is_bus_mute(music_bus))
	music_button.text = "Music: " + ("On" if not AudioServer.is_bus_mute(music_bus) else "Off")
	music_button.grab_focus()
	menu_click_sound.play(menu_click_sound_offset)

func _on_sfx_pressed() -> void:
	AudioServer.set_bus_mute(sfx_bus, not AudioServer.is_bus_mute(sfx_bus))
	sfx_button.text = "SFX: " + ("On" if not AudioServer.is_bus_mute(sfx_bus) else "Off")
	sfx_button.grab_focus()
	menu_click_sound.play(menu_click_sound_offset)

func _on_leaderboard_pressed() -> void:
	pass # Replace with function body.
