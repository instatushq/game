extends ColorRect

const ROUNDS: int = 3
const QUICK_POWER: int = 5
const SLOW_POWER: int = 2
const WRONG_COST: int = 2
const WRONG_TIME: float = 0.9
const MOST_WRONG: int = 3
const QUICK_TIMES: Array[float] = [8.0, 7.0, 6.0, 5.5]

@export_range(10, 60) var game_max_length: float = 30
@export var button_hold_particles: PackedScene = null
var top_container_offset: Vector2 = Vector2(21.0, 14.0)
var bottom_container_offset: Vector2 = Vector2(44.0, 20.0)

@onready var left_group: Array[Node] = $LeftContainer.get_children(false)
@onready var right_group: Array[Node] = $RightContainer.get_children(false)
@onready var button_click_sound: AudioStreamPlayer = $ButtonClick
@onready var button_match_sound: AudioStreamPlayer = $ButtonMatch
@onready var button_mismatch_sound: AudioStreamPlayer = $ButtonMismatch
@onready var issue_countdown: IssueCountdown = $Countdown
@onready var parent: Issue = get_parent().get_parent().get_parent()
@onready var difficulty_manager: DifficultyOrganizer = DifficultyManager
var current_holding_particles_instance: CPUParticles2D = null

enum COLOR_MATCH_COLOR {
	RED,
	BLUE,
	YELLOW,
	GREEN,
	PURPLE
}

var current_selected_node = null

const colors_values = {
	COLOR_MATCH_COLOR.RED: Color("#CC3D94"),
	COLOR_MATCH_COLOR.BLUE: Color("#3159BA"),
	COLOR_MATCH_COLOR.YELLOW: Color("#CC3D40"),
	COLOR_MATCH_COLOR.GREEN: Color("#23DEBC"),
	COLOR_MATCH_COLOR.PURPLE: Color("#02B4CF")
}

var assigned_left_colors: Dictionary = {}
var assigned_right_colors: Dictionary = {}
var connected_colors: Array[COLOR_MATCH_COLOR] = []
var rounds_done: int = 0
var round_time: float = 0.0
var wrong_picks: int = 0
var wrong_buttons: Array[Button] = []
var wrong_for: float = 0.0


func _find_element_in_dictionaries(button: Button) -> Dictionary:	
	var button_id = str(button.get_instance_id())
	
	if assigned_left_colors.has(button_id):
		return {
			"found": true,
			"is_left": true,
			"button": button,
			"color": assigned_left_colors[button_id]
		}
	elif assigned_right_colors.has(button_id):
		return {
			"found": true,
			"is_left": false,
			"button": button,
			"color": assigned_right_colors[button_id]
		}
	
	return {
		"found": false,
		"color": null
	}

func _on_click_colored_button(button: Button) -> void:
	var clicked_button = _find_element_in_dictionaries(button)
	if not clicked_button.found: return

	if current_selected_node == null:
		current_selected_node = clicked_button
		button.get_node("AnimatedSprite2D").play("down")
		button_click_sound.play()
		if current_holding_particles_instance != null:
			current_holding_particles_instance.queue_free()
			current_holding_particles_instance = null

		var particles: CPUParticles2D = button_hold_particles.instantiate()
		particles.color = colors_values[clicked_button.color]
		particles.position = button.position + bottom_container_offset
		var offset_vector: Vector2 = top_container_offset if button.get_parent().name.containsn("left") else bottom_container_offset
		particles.position = offset_vector
		current_holding_particles_instance = particles
		button.add_child(particles)
		particles.reparent(get_parent().get_parent())
		return

	if (not clicked_button.is_left and current_selected_node.is_left) or (clicked_button.is_left and not current_selected_node.is_left):
		if clicked_button.color == current_selected_node.color:
			if current_holding_particles_instance != null:
				current_holding_particles_instance.queue_free()
				current_holding_particles_instance = null

			connected_colors.append(clicked_button.color)
			current_selected_node = null
			_update_buttons_view()
			button_match_sound.play()
			if _is_round_done():
				_finish_round()
		else:
			_show_wrong_pick(button)
		return

	if clicked_button.color != current_selected_node.color:
		_drop_selection()
		_on_click_colored_button(button)

func _drop_selection() -> void:
	current_selected_node.button.get_node("AnimatedSprite2D").play("up")
	current_selected_node = null
	if current_holding_particles_instance != null:
		current_holding_particles_instance.queue_free()
		current_holding_particles_instance = null
	
func _assign_colors_randomly() -> void:
	var used_colors: Array[COLOR_MATCH_COLOR] = []
	
	for buttonNode in left_group:
		buttonNode.get_node("AnimatedSprite2D").play("up")
		var button: Button = buttonNode
		var available_colors = COLOR_MATCH_COLOR.values().filter(func(color_value): return not color_value in used_colors)
		var selected_color = COLOR_MATCH_COLOR.RED
		
		if available_colors.size() > 0:
			selected_color = available_colors[randi() % available_colors.size()]
			used_colors.append(selected_color)
		
		assigned_left_colors[str(button.get_instance_id())] = selected_color
		button.modulate = colors_values[assigned_left_colors[str(button.get_instance_id())]]

	used_colors.clear()
	
	for buttonNode in right_group:
		buttonNode.get_node("AnimatedSprite2D").play("up")
		var button: Button = buttonNode
		var available_colors = COLOR_MATCH_COLOR.values().filter(func(color_value): return not color_value in used_colors)
		var selected_color = COLOR_MATCH_COLOR.RED
		
		if available_colors.size() > 0:
			selected_color = available_colors[randi() % available_colors.size()]
			used_colors.append(selected_color)
		
		assigned_right_colors[str(button.get_instance_id())] = selected_color
		button.modulate = colors_values[assigned_right_colors[str(button.get_instance_id())]]

func _assign_controls() -> void:
	for button in left_group:
		button.pressed.connect(func(): _on_click_colored_button(button))
	for button in right_group:
		button.pressed.connect(func(): _on_click_colored_button(button))

func _ready() -> void:
	_assign_colors_randomly()
	_assign_controls()
	parent.draw_signs = _draw_signs
	parent.issue_opened.connect(func(): issue_countdown.start_game_countdown(game_max_length))

func _process(delta: float) -> void:
	if not parent.is_open or parent.is_finished:
		return
	round_time += delta
	wrong_for = maxf(0.0, wrong_for - delta)

func _quick_time() -> float:
	return QUICK_TIMES[difficulty_manager.current_difficulty]

func _is_round_done() -> bool:
	return connected_colors.size() == COLOR_MATCH_COLOR.size()

func _finish_round() -> void:
	rounds_done += 1
	wrong_for = 0.0
	parent.give_power(QUICK_POWER if round_time <= _quick_time() else SLOW_POWER)
	if rounds_done == ROUNDS:
		_finish_game()
		return
	round_time = -0.4
	await get_tree().create_timer(0.4).timeout
	if parent.is_finished:
		return
	connected_colors.clear()
	_assign_colors_randomly()
	for button in left_group + right_group:
		button.disabled = false

func _finish_game() -> void:
	issue_countdown.timer.stop()
	var mistakes := "no mistakes" if wrong_picks == 0 else Issue.count_of(wrong_picks, "mistake")
	if wrong_picks > MOST_WRONG:
		parent.finish_and_close(false, mistakes)
		return
	var is_complete := rounds_done == ROUNDS
	parent.finish_and_close(is_complete, "%s, %s" % [Issue.count_of(rounds_done, "round"), mistakes])

func _on_time_up() -> void:
	if parent.is_finished:
		return
	if rounds_done == 0:
		parent.issue_failed.emit()
		return
	_finish_game()

func _show_wrong_pick(button: Button) -> void:
	button_mismatch_sound.play()
	wrong_picks += 1
	wrong_buttons = [current_selected_node.button, button]
	wrong_for = WRONG_TIME
	_drop_selection()
	parent.take_power(WRONG_COST)

func _draw_signs(signs: Signs) -> void:
	var middle := roundf(signs.size.x / signs.unit / 2.0)
	for i in ROUNDS:
		var color := Color("28406e")
		if i < rounds_done:
			color = PixelInk.TEAL
		elif i == rounds_done:
			color = PixelInk.LIGHT_TEAL
			signs.glow(Vector2(middle - 1, 30), 24, PixelInk.TEAL, 0.5 if rounds_done == 1 else 0.0)
		signs.ink.block(Vector2(middle - 23 + i * 16, 28), Vector2(13, 4), color)
	if wrong_for > 0.0:
		_draw_wrong_pick(signs)
		return
	var left := clampf(1.0 - round_time / _quick_time(), 0.0, 1.0)
	if left > 0.0:
		signs.ink.words_centered("Quick +%d%%" % QUICK_POWER, Vector2(middle, 48), PixelInk.GOLD, 1.5, true)
		signs.ink.block(Vector2(middle - 36, 53), Vector2(72, 4), Color("3b3320"))
		signs.ink.block(Vector2(middle - 36, 53), Vector2(roundf(72.0 * left), 4), PixelInk.GOLD)

func _draw_wrong_pick(signs: Signs) -> void:
	var strength := minf(1.0, wrong_for * 4.0)
	var top := Vector2.INF
	for button in wrong_buttons:
		var at := parent.screen_place(button, button.size / 2.0).round()
		if at.y < top.y:
			top = at
		signs.glow(at, 46, Color("ff3c54"), 0.7 * strength)
		signs.ink.corners(at, Vector2(13, 9), Color(PixelInk.PALE_RED, strength))
	signs.ink.words_centered("Not the same", top - Vector2(0, 20), Color(PixelInk.PALE_RED, strength), 1.5, true)

func _update_buttons_view() -> void:
	for button in left_group:
		var button_info = _find_element_in_dictionaries(button)
		if button_info.found and button_info.color in connected_colors:
			button.disabled = true
			button.get_node("AnimatedSprite2D").play("down")
			button.modulate = Color.WHITE
	
	for button in right_group:
		var button_info = _find_element_in_dictionaries(button)
		if button_info.found and button_info.color in connected_colors:
			button.disabled = true
			button.get_node("AnimatedSprite2D").play("down")
			button.modulate = Color.WHITE

