class_name GameStats extends Node2D

const RUNS_ADDRESS: String = "https://api.instatus.com/game/runs"
const RETRY_DELAY: float = 10.0
const MOST_TRIES: int = 4

var current_score: int = 0
var run_id: String = ""

var _tries: int = 0
var _request := HTTPRequest.new()
var _retry := Timer.new()

func _ready() -> void:
	_retry.one_shot = true
	_retry.timeout.connect(_ask_for_run)
	_request.request_completed.connect(_on_run_answered)
	add_child(_retry)
	add_child(_request)

## The server times every run from this moment, and only saves a score that fits that time.
func start_run() -> void:
	run_id = ""
	_tries = 0
	_retry.stop()
	_ask_for_run()

func _ask_for_run() -> void:
	_tries += 1
	_request.cancel_request()
	_request.request(RUNS_ADDRESS, [], HTTPClient.METHOD_POST)

func _on_run_answered(_result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if code == 200:
		run_id = JSON.parse_string(body.get_string_from_utf8()).runId
	elif _tries < MOST_TRIES:
		_retry.start(RETRY_DELAY)
