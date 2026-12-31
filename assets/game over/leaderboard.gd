class_name LeaderboardUI extends Control

const LIST_ROWS_WITH_FORM: int = 10
const ROW_HEIGHT: float = 71.0
const BUTTONS_TOP: float = 1163.0
const THIS_MONTH: String = "this-month"
const PAST_RACES: String = "past-races"
const LINK_HINT: String = "Players can click it on the list"
const LOADING_HINT: String = "Check your connection and open it again"
const ERROR_COLOR := Color("ff9a8c")

@onready var race: SpaceRace = get_parent()
@onready var results: RaceResults = $Results
@onready var title: Label = $Title
@onready var note: Label = $Small/Note
@onready var standings: Control = $Standings
@onready var list: ScrollContainer = $Standings/List
@onready var entries_container = $Standings/List/Entries
@onready var past_races: PastRaces = $PastRaces
@onready var empty: Control = $Empty
@onready var empty_title: Label = $Empty/Title
@onready var empty_hint: Label = $Empty/Hint
@onready var start_game_button: Button = $StartGame
@onready var races_button: Button = $Races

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
@onready var hint_label: Label = $LinkForm/Panel/Hint
@onready var hint_color: Color = hint_label.label_settings.font_color
@onready var social_media_url_input: LineEdit = $LinkForm/Panel/Field/LinkEdit
@onready var skip_button: Button = $LinkForm/Panel/Skip
@onready var main_theme: Theme = main_menu_button.theme
@onready var quiet_theme: Theme = races_button.theme
@onready var save_button_form_2: Button = $LinkForm/Panel/Save
var screen_transition: TransitionScreen
@export var entry_scene: PackedScene = null
var is_form_enabled: bool = true

var shown: String = THIS_MONTH
var this_month: String = RaceMonth.current()
var days_left: int = RaceMonth.days_left()
var last_opened: String = RaceResults.ALL_TIME
var listed_races: Array = []
var listed_leaders: Array = []
var ui_entries: Array[LeaderboardEntry] = []

func _ready() -> void:
	name_edit.editable = false
	social_media_container.visible = false
	for i in RaceResults.MOST_PLAYERS:
		var entry: LeaderboardEntry = entry_scene.instantiate()
		entry.visible = false
		entries_container.add_child(entry)
		ui_entries.append(entry)
	
	query_rank_request.request_completed.connect(_on_query_rank_request_completed)
	submit_score_request.request_completed.connect(_on_submit_score_request_completed)
	query_rank_request.set_tls_options(TLSOptions.client_unsafe())
	submit_score_request.set_tls_options(TLSOptions.client_unsafe())
	if race.has_new_score:
		_show_form()
	_show_this_month()

func _input(event: InputEvent) -> void:
	if social_media_container.visible or get_viewport().gui_get_focus_owner() != null:
		return
	if event.is_action_pressed("ui_focus_next"):
		main_menu_button.grab_focus()
		get_viewport().set_input_as_handled()

func _show_form() -> void:
	new_score_label.text = str(current_player_score)
	list.size.y = LIST_ROWS_WITH_FORM * ROW_HEIGHT
	form.visible = true
	save_button.visible = true
	races_button.visible = false
	main_menu_button.theme = quiet_theme
	main_menu_button.position.y = BUTTONS_TOP
	main_menu_button.focus_neighbor_left = main_menu_button.get_path_to(save_button)
	query_rank_request.request("%s/leaderboard/rank/%d?race=current" % [RaceResults.ADDRESS, current_player_score])
	save_button.disabled = true

func _show_this_month() -> void:
	shown = THIS_MONTH
	_write_this_month()
	_show_race([])
	_load_this_month()

func _load_this_month() -> void:
	results.load_races()
	results.load_players(this_month)

func _write_this_month() -> void:
	var days := "day" if days_left == 1 else "days"
	_write_header(RaceMonth.title(this_month), "%d %s left" % [days_left, days], PixelInk.TEAL)

func _write_header(words: String, small: String, color: Color) -> void:
	title.text = words
	note.text = small
	note.self_modulate = color

func _show_race(players: Array) -> void:
	past_races.visible = false
	races_button.text = "Past races"
	list.scroll_vertical = 0
	_show_players(players)

func _show_players(players: Array) -> void:
	standings.visible = true
	empty.visible = false
	start_game_button.visible = false
	if not race.has_new_score:
		main_menu_button.theme = main_theme
	race.show_leaders(players, shown != THIS_MONTH and shown != RaceResults.ALL_TIME)
	for i in ui_entries.size():
		ui_entries[i].visible = i < players.size()
		if i < players.size():
			var player: Dictionary = players[i]
			ui_entries[i].set_entry_data(str(i + 1) + Rank.get_ordinal_suffix(i + 1), player.name, player.score, i + 1, player.socialMediaUrl)

func _show_empty(words: String, hint: String) -> void:
	standings.visible = false
	empty.visible = true
	empty_title.text = words
	empty_hint.text = hint

func _show_past_races() -> void:
	shown = PAST_RACES
	results.stop_loading_players()
	_write_header("Past races", "", PixelInk.TEAL)
	standings.visible = false
	empty.visible = false
	start_game_button.visible = false
	main_menu_button.theme = main_theme
	races_button.text = "This month"
	past_races.visible = true
	if past_races.is_empty:
		race.show_leaders([], false)
		results.load_races()
	else:
		past_races.point_at(last_opened)

func _on_press_races() -> void:
	if shown == PAST_RACES:
		_show_this_month()
	else:
		_show_past_races()

func _on_race_pointed_at(pointed: Dictionary) -> void:
	race.show_leaders(pointed.leaders, pointed.month != RaceResults.ALL_TIME)

func _on_race_opened(opened: Dictionary) -> void:
	shown = opened.month
	last_opened = shown
	if shown == RaceResults.ALL_TIME:
		_write_header("All time", "", PixelInk.ORANGE)
	else:
		_write_header(RaceMonth.title(shown), "Won by " + opened.leaders[0].name, PixelInk.ORANGE)
	_show_race(opened.leaders)
	results.load_players(shown)

func _on_races_loaded(races: Dictionary) -> void:
	var is_new_month: bool = races.month != this_month
	this_month = races.month
	days_left = races.daysLeft
	if shown == THIS_MONTH:
		_write_this_month()
		if is_new_month:
			_show_players([])
			results.load_players(this_month)
	if races.past == listed_races and races.allTime == listed_leaders:
		return
	listed_races = races.past
	listed_leaders = races.allTime
	past_races.show_races(listed_races, listed_leaders)
	races_button.disabled = listed_leaders.is_empty()
	if not listed_races.is_empty():
		last_opened = listed_races[0].month
	if shown == PAST_RACES:
		empty.visible = false
		past_races.visible = true
		past_races.point_at(last_opened)

func _on_races_failed() -> void:
	races_button.disabled = false
	if shown == PAST_RACES and past_races.is_empty:
		past_races.visible = false
		_show_empty("Past races didn't load", LOADING_HINT)

func _on_players_loaded(players: Array) -> void:
	_show_players(players)
	if not players.is_empty():
		return
	_show_empty("Nobody is racing yet", "The first score takes the lead")
	if not race.has_new_score:
		start_game_button.visible = true
		main_menu_button.theme = quiet_theme

func _on_players_failed() -> void:
	_show_empty("The race didn't load", LOADING_HINT)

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

	music.get_node("LateStream").fade_out()

func _on_press_start_game() -> void:
	Ambience.set_playing_track(false)
	screen_transition.transition(func():
		get_tree().change_scene_to_file("res://assets/main scene.tscn")
	,TransitionScreen.TransitionPoint.MIDDLE)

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
		
	var headers = ["Content-Type: application/json"]
	var payload = JSON.stringify({"score": score, "name": player_name, "socialMediaUrl": social_media_url, "runId": Stats.run_id, "repairs": Stats.repairs})

	submit_score_request.request(
		RaceResults.ADDRESS + "/leaderboard",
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
	_load_this_month()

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
