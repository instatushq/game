class_name LateStream extends Node

## Gives the parent audio player a sound that downloads after the game starts.

@export_file("*.ogg") var path: String

var should_play: bool = false

@onready var player: Node = get_parent()

func _ready() -> void:
	should_play = should_play or player.autoplay
	Later.pack_loaded.connect(_attach)
	_attach()

func play() -> void:
	should_play = true
	player.play()

func stop() -> void:
	should_play = false
	player.stop()

func _attach() -> void:
	if player.stream != null or not ResourceLoader.exists(path):
		return
	player.stream = load(path)
	if should_play:
		player.play()
