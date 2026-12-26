extends Node2D

@onready var http: HTTPRequest = $HTTPRequest
@onready var leaderboard: LeaderboardUI = $SpaceRace/Leaderboard
var base_url: String = "https://api.instatus.com/game"
@export var leaderboard_count = 50
var LEADERBOARD_ENTRIES_URL: String = base_url+"/leaderboard?players="+str(leaderboard_count)

func _ready() -> void:
	leaderboard.screen_transition = $"Transition Screen"
	leaderboard.on_added_new_score.connect(_on_leaderboard_on_added_new_score)
	http.request_completed.connect(_on_request_complete)
	http.set_tls_options(TLSOptions.client_unsafe())
	http.request(LEADERBOARD_ENTRIES_URL)

func _on_request_complete(_result: int, _response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var json = JSON.parse_string(body.get_string_from_utf8())
	if json == null:
		push_error("Failed to parse JSON response")
		return
		
	var entries: Array = []
	for entry_data in json:
		entries.append(entry_data)
	
	leaderboard.set_entries_data(entries)

func _on_leaderboard_on_added_new_score() -> void:
	http.set_tls_options(TLSOptions.client_unsafe())
	http.request(LEADERBOARD_ENTRIES_URL)
