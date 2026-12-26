class_name MainMenuAmbience extends AudioStreamPlayer

@onready var late_stream: LateStream = $LateStream

var is_playing_track: bool = false

func set_playing_track(value: bool):
	if value and not is_playing_track:
		late_stream.play()
		is_playing_track = true
	elif not value and is_playing_track:
		late_stream.fade_out()
		is_playing_track = false
