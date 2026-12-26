class_name GameTrack extends AudioStreamPlayer

## Swaps the ship's music for a mini game's own track. A game without a track keeps the ship's music.

const FOLDER: String = "music/"
const FADE_TIME: float = 1.8
const SILENT: float = 0.001

var _tracks: Dictionary[String, AudioStreamOggVorbis] = {}
var _downloading: Dictionary[String, bool] = {}
var _wanted: String = ""
var _fade: Tween
var _amount: float = 0.0

## Turns the music down without disturbing a fade that is still running.
var dip: float = 1.0:
	set(value):
		dip = value
		_mix(_amount)

@onready var ship_music: AudioStreamPlayer = get_parent()

func prepare(track: String) -> void:
	if not OS.has_feature("web") or track.is_empty() or _tracks.has(track) or _downloading.has(track):
		return
	var request := HTTPRequest.new()
	add_child(request)
	request.request_completed.connect(_on_downloaded.bind(track, request))
	if request.request(_address_of(track)) == OK:
		_downloading[track] = true
	else:
		request.queue_free()

func start(track: String) -> void:
	_wanted = track
	prepare(track)
	if not _tracks.has(track):
		return
	if not playing or stream != _tracks[track]:
		stream = _tracks[track]
		play()
	_fade_to(1.0)

func find(track: String) -> AudioStreamOggVorbis:
	return _tracks.get(track)

func finish() -> void:
	_wanted = ""
	if not playing:
		return
	_fade_to(0.0)
	_fade.tween_callback(stop)

func finish_now() -> void:
	_wanted = ""
	if not playing:
		return
	_fade.kill()
	stop()
	_mix(0.0)

func loudness_of(player: AudioStreamPlayer) -> float:
	return sin(_amount * PI / 2.0) if player == self else cos(_amount * PI / 2.0)

func _address_of(track: String) -> String:
	var folder: String = JavaScriptBridge.eval("new URL('%s', document.baseURI).href" % FOLDER)
	return folder + track + ".ogg"

func _on_downloaded(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray, track: String, request: HTTPRequest) -> void:
	request.queue_free()
	_downloading.erase(track)
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return
	var loaded := AudioStreamOggVorbis.load_from_buffer(body)
	if loaded == null:
		return
	loaded.loop = true
	AudioServer.register_stream_as_sample(loaded)
	_tracks[track] = loaded
	if _wanted == track:
		start(track)

func _fade_to(amount: float) -> void:
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_method(_mix, _amount, amount, FADE_TIME)

func _mix(amount: float) -> void:
	_amount = amount
	volume_db = linear_to_db(maxf(loudness_of(self) * dip, SILENT))
	ship_music.volume_db = linear_to_db(maxf(loudness_of(ship_music) * dip, SILENT))
