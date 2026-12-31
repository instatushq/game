class_name AstronautVoice extends AudioStreamPlayer

## Short sounds from inside the helmet. They come with the mini games, so the menu can be quiet at first.

const FOLDER: String = "res://assets/issues/possible_issues/shared/voice/"
const LINES: Dictionary[StringName, Array] = {
	&"win": ["woohoo", "yay"],
	&"lose": ["aww"],
	&"bonus": ["whee", "woohoo"],
	&"hurt": ["ow", "oof", "whoa"],
	&"crushed": ["oof"],
	&"worry": ["uh_oh"],
	&"hello": ["hey", "giggle"],
}
const SMALL_MOMENTS: Array[StringName] = [&"bonus", &"hurt", &"hello"]
const QUIET_TIME: float = 2.5

var _last_line: String = ""
var _spoke_at: float = -INF

## Small moments stay quiet right after another line, so the voice never gets tiring.
func say(moment: StringName) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if moment in SMALL_MOMENTS and now - _spoke_at < QUIET_TIME:
		return
	var path := FOLDER + _pick(LINES[moment]) + ".wav"
	if not ResourceLoader.exists(path):
		return
	_spoke_at = now
	stream = load(path)
	pitch_scale = randf_range(0.96, 1.05)
	play()

func _pick(lines: Array) -> String:
	var fresh := lines.filter(func(line): return line != _last_line)
	_last_line = lines[0] if fresh.is_empty() else fresh.pick_random()
	return _last_line
