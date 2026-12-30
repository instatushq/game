class_name Ending extends Control

## The end of a run: how long the ship stayed up, and a way to play again, save the score or share it.

const RANK_ADDRESS: String = RaceResults.ADDRESS + "/leaderboard/rank/%d?race=current"
const RANK_TIMEOUT: float = 3.0
const NARROW: float = 540.0
## Below this the scene no longer fits beside the words, so it moves under them and shrinks.
const SMALL: float = 480.0
const SMALL_SCENE_WIDE: float = 300.0
const SMALL_SCENE_ZOOM: float = 0.6
const SUN_SHARE: float = 0.692
const SUN_EDGE: float = 114.0
const LEAST_TIME_WIDE: float = 235.0
const WORDS_TALL: float = 134.0
const SMALL_EDGE: float = 12.0
const MOST_SHAKE: float = 5.0
const PLAY_SHADE := Color("0c5e74")
const PLAY_LIGHT := Color("bbfff6")
const PLAY_SIZE := Vector2(152, 24)
const LINK_TALL: float = 24.0
const LINK_EDGE: float = 6.0
const PICTURE_NAME: String = "instatus-game.png"
## Opens the phone's or computer's own share window. Without one, the picture is downloaded.
const SHARE_SCRIPT := """(() => {
	const bytes = Uint8Array.from(atob('%s'), (letter) => letter.charCodeAt(0))
	const file = new File([bytes], '%s', { type: 'image/png' })
	const download = () => {
		const link = document.createElement('a')
		link.href = URL.createObjectURL(file)
		link.download = file.name
		link.click()
		setTimeout(() => URL.revokeObjectURL(link.href), 10000)
	}
	if (!navigator.canShare || !navigator.canShare({ files: [file] })) {
		download()
		return 'saved'
	}
	navigator.share({ files: [file] }).catch((error) => {
		if (error.name !== 'AbortError') download()
	})
	return 'shared'
})()"""

@onready var transitions: TransitionScreen = $"../Transition Screen"
@onready var rank_request: HTTPRequest = $RankRequest
@onready var studio: SubViewport = $Studio
@onready var share_picture: SharePicture = $Studio/SharePicture

var _scene := EndingScene.new()
var _play := InkButton.new()
var _save := InkButton.new()
var _share := InkButton.new()
var _up_for: int = int(Stats.up_for)
var _score_words: String = ""
var _share_word: String = "Share"
var _zoom: float = 1.0
var _margin: float = 48.0
var _is_leaving: bool = false

func _ready() -> void:
	for button in [_play, _save, _share]:
		add_child(button)
	_play.pressed.connect(_leave_for.bind("res://assets/main scene.tscn"))
	_save.pressed.connect(_leave_for.bind("res://assets/game over/game over.tscn"))
	_share.pressed.connect(_share_run)
	share_picture.show_run(_up_for)
	studio.render_target_update_mode = SubViewport.UPDATE_ONCE
	if Calm.is_on:
		_scene.rest()
	resized.connect(_lay_out)
	_lay_out()
	_ask_for_rank()

func _ask_for_rank() -> void:
	rank_request.timeout = RANK_TIMEOUT
	rank_request.request_completed.connect(_on_rank_answered)
	if rank_request.request(RANK_ADDRESS % Stats.current_score) != OK:
		_show_score("")

func _on_rank_answered(_result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var answer = JSON.parse_string(body.get_string_from_utf8()) if code == 200 else null
	if answer == null:
		_show_score("")
		return
	var rank := int(answer.rank)
	_show_score(", %d%s place" % [rank, Rank.get_ordinal_suffix(rank)])

func _show_score(place: String) -> void:
	_score_words = "%d XP%s" % [Stats.current_score, place]
	queue_redraw()

func _process(delta: float) -> void:
	if not Calm.is_on:
		_scene.advance(delta, _play.is_lit())
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.physical_keycode == KEY_SPACE:
		_leave_for("res://assets/main scene.tscn")
	else:
		_scene.skip()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		_scene.skip()

func _leave_for(address: String) -> void:
	if _is_leaving:
		return
	_is_leaving = true
	transitions.transition(func() -> void: get_tree().change_scene_to_file(address), TransitionScreen.TransitionPoint.MIDDLE)

func share_image() -> Image:
	return studio.get_texture().get_image()

func _share_run() -> void:
	if not OS.has_feature("web"):
		return
	var picture := Marshalls.raw_to_base64(share_image().save_png_to_buffer())
	if JavaScriptBridge.eval(SHARE_SCRIPT % [picture, PICTURE_NAME]) == "saved":
		_share_word = "Saved"

func _unit() -> float:
	return size.y / Signs.SCREEN_HEIGHT

func _is_narrow() -> bool:
	return size.x / _unit() < NARROW

func _lay_out() -> void:
	var unit := _unit()
	var wide := size.x / unit
	var is_narrow := _is_narrow()
	_margin = 26.0 if is_narrow else 48.0
	_zoom = minf(SMALL_SCENE_ZOOM, wide / SMALL_SCENE_WIDE) if wide < SMALL else 1.0
	_scene.wide = wide / _zoom
	_scene.ground = roundf((244.0 if is_narrow else 292.0) / _zoom)
	_scene.sun_x = _sun_at(wide)
	_scene.quiet = Rect2(Vector2.ZERO, Vector2(_margin + LEAST_TIME_WIDE, WORDS_TALL) / _zoom)
	_scene.lay_out()
	_place_buttons(unit, is_narrow)

func _sun_at(wide: float) -> float:
	if wide < SMALL:
		return roundf(_scene.wide / 2.0 + 32.0)
	var beside_words := _margin + LEAST_TIME_WIDE + EndingScene.RADIUS
	return roundf(minf(wide - SUN_EDGE, maxf(wide * SUN_SHARE, beside_words)))

func _place_buttons(unit: float, is_narrow: bool) -> void:
	var left := _margin
	var ink := PixelInk.new(self, unit)
	var save_size := Vector2(roundf(ink.width("Save score", 1.5)) + LINK_EDGE * 2.0, LINK_TALL)
	var share_size := Vector2(roundf(ink.width("Share", 1.5)) + LINK_EDGE * 2.0, LINK_TALL)
	if is_narrow:
		_play.put(Rect2(left, 294, size.x / unit - left * 2.0, PLAY_SIZE.y), unit)
		_save.put(Rect2(Vector2(left - LINK_EDGE, 328), save_size), unit)
		_share.put(Rect2(Vector2(size.x / unit - left - share_size.x + LINK_EDGE, 328), share_size), unit)
		return
	_play.put(Rect2(Vector2(left, 326), PLAY_SIZE), unit)
	_save.put(Rect2(Vector2(left + 176.0 - LINK_EDGE, 326), save_size), unit)
	_share.put(Rect2(Vector2(left + 260.0 - LINK_EDGE, 326), share_size), unit)

func _draw() -> void:
	var ink := PixelInk.new(self, _unit())
	var scene_ink := PixelInk.new(self, _unit() * _zoom)
	var wide := size.x / _unit()
	var is_narrow := _is_narrow()
	var nudge := 0.0 if Calm.is_on else _scene.nudge()
	draw_rect(Rect2(Vector2.ZERO, size), EndingScene.GROUND)
	draw_set_transform(Vector2(0, nudge * scene_ink.unit))
	_scene.paint(scene_ink, Signs.SCREEN_HEIGHT / _zoom + MOST_SHAKE)
	draw_set_transform(Vector2.ZERO)
	ink.words("You kept the ship up for", Vector2(_margin, 52 if is_narrow else 56), Color.WHITE, 1.0 if is_narrow else 1.5)
	_draw_time(ink, wide, is_narrow)
	_draw_play(ink)
	_draw_link(ink, _save, "Save score")
	_draw_link(ink, _share, _share_word)
	if not _scene.has_landed:
		return
	if is_narrow:
		ink.words(_score_words, Vector2(_margin, 280), PixelInk.GOLD)
	else:
		ink.words_until(_score_words, Vector2(wide - _margin, 342), PixelInk.GOLD)

func _draw_time(ink: PixelInk, wide: float, is_narrow: bool) -> void:
	var is_final := _scene.has_landed
	var words := RunTime.words_of(_scene.seconds_so_far(_up_for), not is_final)
	var most := wide - _margin - SMALL_EDGE
	if wide >= SMALL:
		most = _scene.sun_x - EndingScene.RADIUS - _margin
	var hop := RunTime.NO_HOP if Calm.is_on else _scene.since_wing_hit()
	var color := PixelInk.GOLD if is_final else Color.WHITE
	RunTime.paint(ink, words, Vector2(_margin - 1.0, 102 if is_narrow else 128), 5.0 if is_narrow else 8.0, most, color, hop)

func _draw_play(ink: PixelInk) -> void:
	var at := _play.place.position
	var wide := _play.place.size.x
	var key_wide := roundf(ink.width("Space", 1.0)) + 8.0
	var key_at := at + Vector2(wide - key_wide - 8.0, 6)
	ink.block(at + Vector2(0, 3), Vector2(wide, PLAY_SIZE.y), PLAY_SHADE)
	ink.block(at, Vector2(wide, PLAY_SIZE.y), PixelInk.LIGHT_TEAL if _play.is_lit() else PixelInk.TEAL)
	ink.block(at, Vector2(wide, 1.5), PLAY_LIGHT)
	ink.words("Play again", at + Vector2(11, 17), PixelInk.SHADE, 2.0)
	if _is_narrow():
		return
	ink.block(key_at + Vector2(0, 1), Vector2(key_wide, 11), PixelInk.KEY_DARK)
	ink.block(key_at, Vector2(key_wide, 10.5), PixelInk.KEY)
	ink.words("Space", key_at + Vector2(4.5, 7.5), PixelInk.STONE, 1.0)

func _draw_link(ink: PixelInk, link: InkButton, word: String) -> void:
	var at := link.place.position + Vector2(LINK_EDGE, 16)
	ink.words(word, at, PixelInk.LIGHT_TEAL if link.is_lit() else Color.WHITE)
	if link.is_lit():
		ink.block(at + Vector2(0, 3), Vector2(roundf(ink.width(word, 1.5)) - 1.0, 1), PixelInk.TEAL)
