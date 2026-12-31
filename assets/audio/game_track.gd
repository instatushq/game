class_name GameTrack extends AudioStreamPlayer

## Swaps the ship's music for a mini game's own track. A game without a track keeps the ship's music.

const FOLDER: String = "music/"
const FADE_TIME: float = 1.8
const OPENING_FADE: float = 0.7
const SWITCH_OFFSET: float = 0.05
const SHIP_BEAT: float = 60.0 / 170.0
const SHIP_SONG_BEATS: int = 304
const SHORTEST_FADE: float = 0.22
const SILENT: float = 0.001
const MUFFLED: String = "-muffled"

## The chord that welcomes you back has started, right on a beat of the ship's song.
signal came_home

var _tracks: Dictionary[String, AudioStreamOggVorbis] = {}
var _downloading: Dictionary[String, bool] = {}
var _wanted: String = ""
var _fade: Tween
var _amount: float = 0.0
var _chord_place: float = 0.0

## Turns the music down without disturbing a fade that is still running.
## A track with a muffled copy fades over to that copy instead.
var dip: float = 1.0:
	set(value):
		dip = value
		_follow_muffled()
		_mix(_amount)

## Turns every song down while the countdown voice speaks.
var hush: float = 1.0:
	set(value):
		hush = value
		_mix(_amount)

@onready var ship_music: AudioStreamPlayer = get_parent()
@onready var chord: AudioStreamPlayer = $"../Chord"
@onready var switch_sound: AudioStreamPlayer = $"../Switch"
@onready var muffled: AudioStreamPlayer = $"../Muffled"

func _ready() -> void:
	set_process(false)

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

## The menu's click covers the change from the ship's song to the mini game's own.
func open(track: String) -> void:
	click()
	if not track.is_empty():
		start(track)

func click() -> void:
	switch_sound.play(SWITCH_OFFSET)

func start(track: String) -> void:
	set_process(false)
	_wanted = track
	prepare(track)
	if not _tracks.has(track):
		return
	if not playing or stream != _tracks[track]:
		stream = _tracks[track]
		play()
	_fade_to(1.0, OPENING_FADE)

func find(track: String) -> AudioStreamOggVorbis:
	return _tracks.get(track)

func _follow_muffled() -> void:
	if dip >= 1.0:
		muffled.stop()
		return
	var copy := find(_wanted + MUFFLED)
	if copy == null or not playing or muffled.playing:
		return
	muffled.stream = copy
	muffled.play(get_playback_position())

func finish() -> void:
	_wanted = ""
	if not playing:
		return
	_fade_to(0.0)
	_fade.tween_callback(stop)

## The mini game's song gives way to a chord on the next beat of the ship's song.
func come_home() -> void:
	_wanted = ""
	var wait := SHIP_BEAT - fposmod(_song_place(), SHIP_BEAT)
	if wait < SHORTEST_FADE:
		wait += SHIP_BEAT
	_chord_place = _song_place() + wait
	_fade_to(0.0, wait)
	set_process(true)

## Follows the song itself, so the chord stays on the beat even after a slow frame.
func _process(_delta: float) -> void:
	var song_length := SHIP_BEAT * SHIP_SONG_BEATS
	var wait := wrapf(_chord_place - _song_place(), -song_length / 2.0, song_length / 2.0)
	if wait > AudioServer.get_output_latency() / 2.0 and ship_music.playing:
		return
	set_process(false)
	stop()
	chord.play()
	came_home.emit()

func _song_place() -> float:
	return ship_music.get_playback_position() + AudioServer.get_time_since_last_mix()

func finish_now() -> void:
	set_process(false)
	_wanted = ""
	if _fade != null:
		_fade.kill()
	stop()
	muffled.stop()
	_mix(0.0)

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

func _fade_to(amount: float, seconds: float = FADE_TIME) -> void:
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_method(_mix, _amount, amount, seconds)

func _mix(amount: float) -> void:
	_amount = amount
	volume_db = linear_to_db(maxf(sin(amount * PI / 2.0) * dip * hush, SILENT))
	muffled.volume_db = linear_to_db(maxf(sin(amount * PI / 2.0) * sqrt(1.0 - dip * dip) * hush, SILENT))
	ship_music.volume_db = linear_to_db(maxf(cos(amount * PI / 2.0) * hush, SILENT))
