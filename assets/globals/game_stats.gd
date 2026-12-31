class_name GameStats extends Node2D

signal place_answered

const RUNS_ADDRESS: String = "https://api.instatus.com/game/runs"
const PLACE_ADDRESS: String = "https://api.instatus.com/game/leaderboard/rank/%d?race=current"
const PLACE_TIMEOUT: float = 5.0
const NO_PLACE: int = 0
## All the tries fit in the first 45 seconds, so the server's clock never falls far behind the game.
const REQUEST_TIMEOUT: float = 8.0
const RETRY_DELAY: float = 4.0
const MOST_TRIES: int = 4
const CHECK_IN_DELAY: float = 30.0

var current_score: int = 0
var repairs: int = 0
var run_id: String = ""
var up_for: float = 0.0
## The place this score would have among the players of this month.
var place: int = NO_PLACE
var is_asking_for_place: bool = false

var _tries: int = 0
var _request := HTTPRequest.new()
var _retry := Timer.new()
var _check_in_request := HTTPRequest.new()
var _check_in := Timer.new()
var _place_request := HTTPRequest.new()
var _asked_score: int = -1

func _ready() -> void:
	_request.timeout = REQUEST_TIMEOUT
	_check_in_request.timeout = REQUEST_TIMEOUT
	_place_request.timeout = PLACE_TIMEOUT
	_place_request.request_completed.connect(_on_place_answered)
	_retry.one_shot = true
	_retry.timeout.connect(_ask_for_run)
	_request.request_completed.connect(_on_run_answered)
	_check_in.timeout.connect(_send_check_in)
	for node in [_retry, _request, _check_in, _check_in_request, _place_request]:
		add_child(node)

## The server follows every run from this moment, and only saves a score that fits what it saw.
func start_run() -> void:
	run_id = ""
	current_score = 0
	repairs = 0
	up_for = 0.0
	_asked_score = -1
	_tries = 0
	_retry.stop()
	_check_in.start(CHECK_IN_DELAY)
	_ask_for_run()

func follow_time(delta: float) -> void:
	up_for += delta

func finish_run() -> void:
	_check_in.stop()

## Asked as soon as the lights go out, so the answer is there when the end screen opens.
func ask_for_place() -> void:
	if _asked_score == current_score:
		return
	_asked_score = current_score
	place = NO_PLACE
	_place_request.cancel_request()
	is_asking_for_place = _place_request.request(PLACE_ADDRESS % current_score) == OK

func _on_place_answered(_result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var answer = JSON.parse_string(body.get_string_from_utf8()) if code == 200 else null
	if answer is Dictionary:
		place = int(answer.get("rank", NO_PLACE))
	is_asking_for_place = false
	place_answered.emit()

func _send_check_in() -> void:
	if run_id.is_empty(): return
	_check_in_request.cancel_request()
	_check_in_request.request(
		RUNS_ADDRESS + "/" + run_id + "/check-ins",
		["Content-Type: application/json"],
		HTTPClient.METHOD_POST,
		JSON.stringify({"score": current_score, "repairs": repairs})
	)

func _ask_for_run() -> void:
	_tries += 1
	_request.cancel_request()
	_request.request(RUNS_ADDRESS, [], HTTPClient.METHOD_POST)

func _on_run_answered(_result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if code == 200:
		run_id = JSON.parse_string(body.get_string_from_utf8()).runId
	elif _tries < MOST_TRIES:
		_retry.start(RETRY_DELAY)
