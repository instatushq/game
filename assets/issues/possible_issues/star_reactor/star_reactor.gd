extends ColorRect

@onready var input_grid: GridContainer = $AnimatedTextureRect/InputGrid
@onready var all_buttons = input_grid.get_children()
@onready var background: AnimatedTextureRect = $AnimatedTextureRect
@onready var screens_vhs_effect: AnimatedTextureRect = $AnimatedTextureRect/ScreenVHS
@onready var screens_glow: TextureRect = $AnimatedTextureRect/TVGlow
@onready var progress_dots: HBoxContainer = $AnimatedTextureRect/ProgressDots
@onready var result_label: Label = $AnimatedTextureRect/result
@onready var game_title_label: Label = $AnimatedTextureRect/title
@onready var parent: Issue = get_parent()
@onready var button_tick: AudioStreamPlayer = $ButtonTick
@onready var difficulty_manager: DifficultyOrganizer = DifficultyManager

const FIRST_LENGTH: int = 3
const GOAL_LENGTHS: Array[int] = [6, 7, 8, 8]
const POWER_BY_LENGTH: Dictionary[int, int] = {3: 1, 4: 2, 5: 4, 6: 6, 7: 7, 8: 8}
const MOST_MISTAKES: int = 2
const SLOWEST_FLASH: float = 0.34
const FASTEST_FLASH: float = 0.2
const DISC_RADIUS: float = 11.0

var buttonSequence: Array[int] = []
var correctSequence: Array[int] = []
var goal: int = 6
var shown_count: int = 0
var pressed_count: int = 0
var mistakes: int = 0
var canAcceptInput: bool = false
var isShowingSequence: bool = false

const TO_REMEMBER = Color("#00b093")
const REMEMBERED = Color("#25e9b4")
const TO_COME = Color("#0a4ca0")
const WATCH_TEXT = Color("#cbdbfc")
const SHOWING = Color("f7f8f8")
const TEXT_LIGHT := Color(1.4, 1.4, 1.4)
const RIGHT_TEXT = Color("#25e9b4")
const WRONG_TEXT = Color("#ff9a8c")

var buttons_pitches: Array[float] = [.75, .7, .65, .6, .55, .5, .45, .4, .35, .3]

signal on_button_preview(button: SequenceTextureButton)
signal on_button_successful_press(button: SequenceTextureButton)
signal on_button_failed_press(button: SequenceTextureButton)

func _grow_sequence(length: int) -> void:
	while correctSequence.size() < length:
		var next := randi() % 9
		if correctSequence.is_empty() or correctSequence[-1] != next:
			correctSequence.append(next)
	_show_sequence()

func _show_sequence() -> void:
	if isShowingSequence:
		return
	_toggle_cursor_icon_for_buttons(false)
	isShowingSequence = true
	canAcceptInput = false
	pressed_count = 0
	shown_count = 0
	buttonSequence.clear()
	_say("Watch %d" % correctSequence.size(), WATCH_TEXT)
	_color_dots(TO_REMEMBER)

	var progress := float(correctSequence.size() - FIRST_LENGTH) / (GOAL_LENGTHS[-1] - FIRST_LENGTH)
	var flash_time := lerpf(SLOWEST_FLASH, FASTEST_FLASH, progress)
	for number in correctSequence:
		var button: SequenceTextureButton = _button(number)
		button.set_sequence_texture(SequenceTextureButton.SequenceState.SHOWING)
		shown_count += 1
		on_button_preview.emit(button)
		await get_tree().create_timer(flash_time).timeout
		button.set_sequence_texture(SequenceTextureButton.SequenceState.NEUTRAL)
		await get_tree().create_timer(0.1).timeout

	shown_count = 0
	isShowingSequence = false
	canAcceptInput = true
	_say("Your turn", WATCH_TEXT)
	_toggle_cursor_icon_for_buttons(true)

func _button(number: int) -> SequenceTextureButton:
	return input_grid.get_node(str(number))

func _on_button_pressed(button: SequenceTextureButton) -> void:
	if not canAcceptInput or isShowingSequence:
		return

	var button_number := int(button.name)
	if button_number != correctSequence[buttonSequence.size()]:
		on_button_failed_press.emit(button)
		_show_mistake()
		return

	buttonSequence.append(button_number)
	pressed_count = buttonSequence.size()
	button.set_sequence_texture(SequenceTextureButton.SequenceState.CORRECT)
	on_button_successful_press.emit(button)
	if pressed_count == correctSequence.size():
		_finish_sequence()

func _finish_sequence() -> void:
	var length := correctSequence.size()
	canAcceptInput = false
	_toggle_cursor_icon_for_buttons(false)
	_say("%d right" % length, RIGHT_TEXT)
	_color_dots(REMEMBERED)
	parent.give_power(POWER_BY_LENGTH[length])
	if length == goal:
		var mistake_words := "no mistakes" if mistakes == 0 else Issue.count_of(mistakes, "mistake")
		var did_well := mistakes <= MOST_MISTAKES
		await get_tree().create_timer(0.7).timeout
		parent.finish_and_close(did_well, "%d in a row, %s" % [length, mistake_words] if did_well else mistake_words)
		return
	await get_tree().create_timer(0.8).timeout
	_set_buttons_sequence_texture(SequenceTextureButton.SequenceState.NEUTRAL)
	_grow_sequence(length + 1)

func _set_buttons_sequence_texture(state: SequenceTextureButton.SequenceState) -> void:
	for button in input_grid.get_children():
		button.set_sequence_texture(state)

func _show_mistake() -> void:
	mistakes += 1
	pressed_count = 0
	canAcceptInput = false
	_toggle_cursor_icon_for_buttons(false)
	_set_buttons_sequence_texture(SequenceTextureButton.SequenceState.INCORRECT)
	_say("Try again", WRONG_TEXT)
	await get_tree().create_timer(0.5).timeout
	_set_buttons_sequence_texture(SequenceTextureButton.SequenceState.NEUTRAL)
	await get_tree().create_timer(0.3).timeout
	_show_sequence()

func _say(text: String, color: Color) -> void:
	result_label.text = text
	result_label.label_settings.font_color = color

func _add_dots() -> void:
	while progress_dots.get_child_count() < goal:
		progress_dots.add_child(progress_dots.get_child(0).duplicate())
	_color_dots(TO_REMEMBER)

func _color_dots(color: Color) -> void:
	for i in progress_dots.get_child_count():
		progress_dots.get_child(i).modulate = color if i < maxi(correctSequence.size(), FIRST_LENGTH) else TO_COME

func _place_of(index: int) -> Vector2:
	var button := _button(correctSequence[index])
	return parent.screen_place(button, button.size / 2.0)

func _draw_signs(signs: Signs) -> void:
	for i in shown_count:
		var strength := 1.0 - 0.22 * (shown_count - 1 - i)
		if strength <= 0.1:
			continue
		var at := _place_of(i)
		if i < shown_count - 1:
			signs.glow(at, 24, PixelInk.TEAL, 0.5 * strength)
			signs.ink.disc(at, DISC_RADIUS, Color(PixelInk.TEAL, 0.7 * strength))
			var next := _place_of(i + 1)
			var step := (next - at).normalized() * 19.0
			signs.ink.line(at + step, next - step, Color(PixelInk.LIGHT_TEAL, strength))
		else:
			signs.glow(at, 46, PixelInk.TEAL, 0.8)
			signs.ink.disc(at, DISC_RADIUS, SHOWING)
	for i in pressed_count:
		if correctSequence.find(correctSequence[i], i + 1) in range(i + 1, pressed_count):
			continue
		signs.ink.words_centered(str(i + 1), _place_of(i) + Vector2(0.5, 5), Color("05433f"), 2.0)

func _on_background_animation_ending(animation_name: String) -> void:
	if animation_name == "intro":
		background.play("normal")
		input_grid.visible = true
		screens_vhs_effect.visible = true
		screens_glow.visible = true
		result_label.visible = true
		game_title_label.visible = true
		await get_tree().create_timer(0.6).timeout
		_grow_sequence(FIRST_LENGTH)
		for button in input_grid.get_children():
			button.connect("pressed", _on_button_pressed.bind(button))

func _ready() -> void:
	_toggle_cursor_icon_for_buttons(false)
	input_grid.visible = false
	screens_vhs_effect.visible = false
	screens_glow.visible = false
	game_title_label.visible = false
	result_label.visible = false
	parent.issue_opened.connect(func(): background.play("intro"))
	background.on_animation_ending.connect(_on_background_animation_ending)
	on_button_preview.connect(func(button: SequenceTextureButton):
		button_tick.pitch_scale = buttons_pitches[int(button.name)]
		button_tick.play(0.0)
	)

	on_button_successful_press.connect(func(button: SequenceTextureButton):
		button_tick.pitch_scale = buttons_pitches[int(button.name)]
		button_tick.play(0.0)
	)
	goal = GOAL_LENGTHS[difficulty_manager.current_difficulty]
	result_label.label_settings = result_label.label_settings.duplicate()
	result_label.self_modulate = TEXT_LIGHT
	_add_dots()
	parent.draw_signs = _draw_signs

func _toggle_cursor_icon_for_buttons(pointer: bool) -> void:
	if not pointer:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	
	for button in all_buttons:
		var typed_button: TextureButton = button
		typed_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if pointer else Control.CURSOR_ARROW
