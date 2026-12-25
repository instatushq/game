class_name GameTrack extends AudioStreamPlayer

## Swaps the ship's music for a mini game's own track. A game without a track keeps the ship's music.

const FOLDER: String = "music/"
const FADE_TIME: float = 0.4
const SILENT: float = 0.001

var _tracks: Dictionary[String, AudioStreamOggVorbis] = {}
var _downloading: Dictionary[String, bool] = {}
var _wanted: String = ""
var _fade: Tween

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
	stream = _tracks[track]
	volume_db = linear_to_db(SILENT)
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
	ship_music.volume_db = 0.0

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
	_fade.tween_method(_mix, db_to_linear(volume_db), amount, FADE_TIME)

func _mix(amount: float) -> void:
	volume_db = linear_to_db(maxf(amount, SILENT))
	ship_music.volume_db = linear_to_db(maxf(1.0 - amount, SILENT))
