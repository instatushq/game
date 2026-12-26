class_name LateStream extends Node

## Gives the parent audio player a sound that downloads after the game starts.

@export_file("*.ogg") var path: String

const FADE_TIME: float = 1.6
const SILENT: float = 0.001

var should_play: bool = false
var _fade: Tween

@onready var player: Node = get_parent()
@onready var _volume: float = player.volume_db

func _ready() -> void:
	should_play = should_play or player.autoplay
	Later.pack_loaded.connect(_attach)
	_attach()

func play() -> void:
	should_play = true
	_stop_fading()
	player.volume_db = _volume
	player.play()

func fade_out() -> void:
	should_play = false
	_stop_fading()
	_fade = create_tween()
	_fade.tween_method(_set_loudness, 1.0, 0.0, FADE_TIME)
	_fade.tween_callback(player.stop)

func _attach() -> void:
	if player.stream != null or not ResourceLoader.exists(path):
		return
	player.stream = load(path)
	if should_play:
		player.play()

func _stop_fading() -> void:
	if _fade != null:
		_fade.kill()

func _set_loudness(amount: float) -> void:
	player.volume_db = _volume + linear_to_db(maxf(amount, SILENT))
