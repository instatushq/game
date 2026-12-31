class_name LaunchSound extends AudioStreamPlayer

## A voice counts down to the start of a mini game.
## Every number is its own short clip, since the web build can't keep one long clip in step with the count.

const FOLDER: String = "res://assets/issues/possible_issues/shared/voice/"
const NUMBERS: Array[String] = ["", "count_one", "count_two", "count_three"]
const HUSHED: float = 0.4
const HUSH_TIME: float = 0.35

@onready var game_track: GameTrack = $"../GameTrack"

var _issue: Issue
var _called: int = 0
var _hush: Tween

func _ready() -> void:
	set_process(false)

func count_down(issue: Issue) -> void:
	_issue = issue
	_called = NUMBERS.size()
	issue.issue_started.connect(_finish)
	issue.issue_closed.connect(_stop)
	_hush_music(HUSHED)
	set_process(true)

func _process(_delta: float) -> void:
	if not is_instance_valid(_issue):
		_stop()
		return
	var number := ceili(_issue.starts_in)
	if number >= _called or number < 1:
		return
	_called = number
	_say(FOLDER + NUMBERS[number] + ".wav")

func _finish() -> void:
	set_process(false)
	_hush_music(1.0)

func _stop() -> void:
	_finish()
	stop()

func _say(path: String) -> void:
	stream = load(path)
	play()

func _hush_music(amount: float) -> void:
	if _hush != null:
		_hush.kill()
	_hush = create_tween()
	_hush.tween_property(game_track, "hush", amount, HUSH_TIME)
