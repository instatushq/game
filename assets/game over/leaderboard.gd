class_name LeaderboardUI extends Control

signal on_added_new_score

const LIST_ROWS_WITH_FORM: int = 10
const ROW_HEIGHT: float = 71.0
const MENU_COLUMN := Vector2(649, 488)
const BUTTONS_TOP: float = 1163.0
const LINK_HINT: String = "Players can click it on the list"
const ERROR_COLOR := Color("ff9a8c")

@onready var race: SpaceRace = get_parent()
@onready var list: ScrollContainer = $List
@onready var entries_container = $List/Entries

@onready var submit_score_request: HTTPRequest = $SubmitScore
@onready var query_rank_request: HTTPRequest = $QueryRank
@onready var form: Panel = $Form
@onready var score_rank: Label = $Form/Rank
@onready var name_edit: LineEdit = $Form/NameEdit
@onready var new_score_label: Label = $Form/Score
@onready var save_button: Button = $Save
@onready var main_menu_button: Button = $MainMenu
@onready var social_media_container: ColorRect = $LinkForm
@onready var current_player_score = Stats.current_score
@onready var music: AudioStreamPlayer = Music
@onready var music_volume: float = music.volume_db
@onready var hint_label: Label = $LinkForm/Panel/Hint
@onready var hint_color: Color = hint_label.label_settings.font_color
@onready var social_media_url_input: LineEdit = $LinkForm/Panel/Field/LinkEdit
@onready var skip_button: Button = $LinkForm/Panel/Skip
@onready var save_button_form_2: Button = $LinkForm/Panel/Save
var screen_transition: TransitionScreen
@export var entry_scene: PackedScene = null
var is_form_enabled: bool = true

var entries_data: Array = []
var ui_entries: Array[LeaderboardEntry] = []
var base_url: String = "https://api.instatus.com/game"

@export var displayed_entries_count: int = 50

signal on_entries_data_updated

func _ready() -> void:
	name_edit.editable = false
	social_media_container.visible = false
	for i in displayed_entries_count:
		var entry: LeaderboardEntry = entry_scene.instantiate()
		entries_container.add_child(entry)
		ui_entries.append(entry)
		entry.set_entry_data("N/A", "N/A", 0, i + 1, "")
	
	on_entries_data_updated.connect(_on_entries_data_updated)
	query_rank_request.request_completed.connect(_on_query_rank_request_completed)
	submit_score_request.request_completed.connect(_on_submit_score_request_completed)
	query_rank_request.set_tls_options(TLSOptions.client_unsafe())
	submit_score_request.set_tls_options(TLSOptions.client_unsafe())
	if race.has_new_score:
		_show_form()

func _show_form() -> void:
	new_score_label.text = str(current_player_score)
	list.size.y = LIST_ROWS_WITH_FORM * ROW_HEIGHT
	form.visible = true
	save_button.visible = true
	main_menu_button.theme = skip_button.theme
	main_menu_button.position = Vector2(MENU_COLUMN.x, BUTTONS_TOP)
	main_menu_button.size.x = MENU_COLUMN.y
	query_rank_request.request(base_url+"/leaderboard/rank/" + str(current_player_score))
	name_edit.grab_focus()
	save_button.disabled = true

func set_entries_data(entries: Array) -> void:
	entries_data = entries
	on_entries_data_updated.emit()

func _update_entries_values() -> void:
	for i in entries_data.size():
		var ordinal_suffix = Rank.get_ordinal_suffix(i + 1)
		ui_entries[i].set_entry_data(str(i + 1) + ordinal_suffix, entries_data[i].name, entries_data[i].score, i + 1, entries_data[i].socialMediaUrl)

func _on_entries_data_updated() -> void:
	race.show_leaders(entries_data)
	_update_entries_values()

func _on_query_rank_request_completed(_result: int, _response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var json = JSON.parse_string(body.get_string_from_utf8())
	if json == null:
		push_error("Failed to parse JSON response")
		score_rank.text = "N/A"
		return
	
	score_rank.text = str(int(json.rank)) + Rank.get_ordinal_suffix(int(json.rank))
	race.your_place = score_rank.text
	name_edit.editable = true
	name_edit.grab_focus()

func _on_press_main_menu() -> void:
	screen_transition.transition(func():
		get_tree().change_scene_to_file("res://assets/main menu/main menu.tscn")
	,TransitionScreen.TransitionPoint.MIDDLE)

	var tween = create_tween()
	tween.tween_property(music, "volume_db", -80.0, 0.4)  # Fade to silence over 0.5 seconds
	await tween.finished
	music.get_node("LateStream").stop()
	music.volume_db = music_volume

func _on_save_score_pressed() -> void:
	_ask_for_link()

func _on_name_edit_text_submitted(_new_text: String) -> void:
	if not save_button.disabled:
		_ask_for_link()

func _on_link_edit_text_submitted(_new_text: String) -> void:
	_on_click_social_media_save()

func _ask_for_link() -> void:
	_show_hint(LINK_HINT, hint_color)
	social_media_container.visible = true
	toggle_form(false)
	social_media_url_input.grab_focus()

func _show_hint(text: String, color: Color) -> void:
	hint_label.text = text
	hint_label.label_settings.font_color = color

func save_score(score: int, player_name: String, social_media_url: String) -> void:
	if player_name.strip_edges().is_empty():
		return
		
	var signature = EncryptLoad.encrypt_payload(JSON.stringify({"score": score, "name": player_name, "socialMediaUrl": social_media_url}))
	var headers = ["Content-Type: application/json", "X-Instatus-Signature: " + signature]
	var payload = JSON.stringify({"score": score, "name": player_name, "socialMediaUrl": social_media_url})

	submit_score_request.request(
		base_url+"/leaderboard",
		headers,
		HTTPClient.METHOD_POST,
		payload
	)

func _on_submit_score_request_completed(_result: int, _response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if _response_code != 200:
		_show_hint(body.get_string_from_utf8(), ERROR_COLOR)
		skip_button.disabled = false
		save_button_form_2.disabled = false
		social_media_url_input.editable = true
		return
	
	var json = JSON.parse_string(body.get_string_from_utf8())
	if json == null:
		_show_hint(body.get_string_from_utf8(), ERROR_COLOR)
		toggle_form(true)
		return
		
	social_media_container.visible = false
	toggle_form(false)
	on_added_new_score.emit()

func toggle_form(enabled: bool) -> void:
	is_form_enabled = enabled
	save_button.disabled = not enabled
	save_button.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	name_edit.editable = enabled
	name_edit.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	name_edit.selecting_enabled = enabled
	name_edit.caret_blink = enabled
	if not enabled:
		name_edit.release_focus()

func _on_name_edit_text_changed(new_text: String) -> void:
	var filtered_text = ""
	for character in new_text:
		if character.is_valid_identifier():
			filtered_text += character
	
	# If the text was modified, update the LineEdit
	if filtered_text != new_text:
		name_edit.text = filtered_text
		name_edit.caret_column = filtered_text.length()
	
	save_button.disabled = filtered_text.is_empty()

func _on_click_social_media_save() -> void:
	skip_button.disabled = true
	save_button_form_2.disabled = true
	social_media_url_input.editable = false
	var social_media_url_text = social_media_url_input.text
	save_score(current_player_score, name_edit.text, social_media_url_text)

func _on_click_social_media_skip() -> void:
	skip_button.disabled = true
	save_button_form_2.disabled = true
	social_media_url_input.editable = false
	save_score(current_player_score, name_edit.text, "")

func _on_close_form_pressed() -> void:
	social_media_container.visible = false
	toggle_form(true)
	social_media_url_input.text = ""
