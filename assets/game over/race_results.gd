class_name RaceResults extends Node

## Reads the races from the server. What it has already read shows again at once while it is read again.

signal races_loaded(races: Dictionary)
signal races_failed
signal players_loaded(players: Array)
signal players_failed

const ADDRESS: String = "https://api.instatus.com/game"
const ALL_TIME: String = "all-time"
const MOST_PLAYERS: int = 50

@onready var races_request: HTTPRequest = $Races
@onready var players_request: HTTPRequest = $Players

var _players_by_race: Dictionary = {}
var _asked_race: String = ""

func _ready() -> void:
	for request: HTTPRequest in [races_request, players_request]:
		request.set_tls_options(TLSOptions.client_unsafe())
	races_request.request_completed.connect(_on_races_completed)
	players_request.request_completed.connect(_on_players_completed)

func load_races() -> void:
	races_request.cancel_request()
	races_request.request(ADDRESS + "/races")

func load_players(asked_race: String) -> void:
	stop_loading_players()
	_asked_race = asked_race
	if _players_by_race.has(asked_race):
		players_loaded.emit(_players_by_race[asked_race])
	var path := "/leaderboard" if asked_race == ALL_TIME else "/races/" + asked_race
	players_request.request("%s%s?players=%d" % [ADDRESS, path, MOST_PLAYERS])

func stop_loading_players() -> void:
	players_request.cancel_request()

func _on_races_completed(_result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var races = JSON.parse_string(body.get_string_from_utf8()) if code == 200 else null
	if races is Dictionary:
		_forget_all_but(races.month)
		races_loaded.emit(races)
	else:
		races_failed.emit()

## A new list can have new winners, so older standings must not show under it.
func _forget_all_but(month: String) -> void:
	for race in _players_by_race.keys():
		if race != month:
			_players_by_race.erase(race)

func _on_players_completed(_result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var players = JSON.parse_string(body.get_string_from_utf8()) if code == 200 else null
	if players is Array:
		_players_by_race[_asked_race] = players
		players_loaded.emit(players)
	elif not _players_by_race.has(_asked_race):
		players_failed.emit()
