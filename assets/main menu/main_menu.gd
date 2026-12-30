extends Node2D

const SCREEN_DIM: float = 0.7
const SCREEN_LIT: float = 0.25

@onready var transitions: TransitionScreen = $"Transition Screen"
@onready var start_game_button: Button = $"Ship/Control/Start Game"
@onready var leaderboard_button: Button = $"Ship/Control/Leaderboard"
@onready var options_button: Button = $Ship/Control/Node2D/Options
@onready var options_board: OptionsBoard = $CanvasLayer/OptionsBoard
@onready var vhs: TextureRect = $CanvasLayer/VHS
@onready var start_game_screen: CanvasItem = $"Ship/Control/Start Game/ColorRect"
@onready var leaderboard_screen: CanvasItem = $Ship/Control/Leaderboard/TextureRect
@onready var options_screen: CanvasItem = $Ship/Control/Node2D/TextureRect
@onready var menu_astronaut: MenuAstronaut = $Astronaut
@onready var menu_hover_sound: AudioStreamPlayer = $MenuHover
@onready var menu_click_sound: AudioStreamPlayer = $MenuClick
@onready var start_game_sound: AudioStreamPlayer = $StartGame
@onready var ambience_global: MainMenuAmbience = Ambience
var menu_click_sound_offset: float = 0.05

func _process(_delta: float) -> void:
	menu_astronaut.stand_away_from_mouse = options_board.visible

func _ready() -> void:
	ambience_global.set_playing_track(true)
	transitions.on_transition_finish.connect(_switch_to_game)
	_light_screen(null)
	options_board.closed.connect(_light_screen.bind(null))
	options_board.switched.connect(_on_option_switched)
	vhs.visible = not Calm.is_on

func _input(event: InputEvent) -> void:
	if options_board.visible:
		if event.is_action_pressed("ui_cancel"):
			options_board.close()
		return
	if event.is_action_pressed("ui_focus_next") and get_viewport().gui_get_focus_owner() == null:
		options_button.grab_focus()
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_focus_prev"):
		if get_viewport().gui_get_focus_owner() != null:
			get_viewport().gui_get_focus_owner().release_focus()

func _on_click_start_game() -> void:
	transitions.transition(_switch_to_game, TransitionScreen.TransitionPoint.MIDDLE)
	start_game_sound.play()

func _on_click_options() -> void:
	options_board.open()
	_light_screen(options_screen)
	menu_click_sound.play(menu_click_sound_offset)

func _on_option_switched() -> void:
	vhs.visible = not Calm.is_on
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

func _on_hover_leaderboard() -> void:
	menu_hover_sound.play(0.1)
	_light_screen(leaderboard_screen)
	leaderboard_button.grab_focus()

func _on_unhover_start_game() -> void:
	_light_screen(null)
	if get_viewport().gui_get_focus_owner() == start_game_button:
		start_game_button.release_focus()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _on_hover_options() -> void:
	menu_hover_sound.play(0.1)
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

func _on_leaderboard_pressed() -> void:
	pass # Replace with function body.
