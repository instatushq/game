class_name Ending extends Control

## The end of a run: how long the ship stayed up, and a way to play again, save the score or share it.

const RANK_ADDRESS: String = "https://api.instatus.com/game/leaderboard/rank/"
const RANK_TIMEOUT: float = 3.0
const ARRIVAL: float = 1.3
const NARROW: float = 540.0
const PALE := Color("c4ceff")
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
var _time_words: String = clock_words(Stats.up_for)
var _score_words: String = ""
var _share_word: String = "Share"
var _arrived: float = 0.0
var _is_leaving: bool = false

static func clock_words(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]

func _ready() -> void:
	for button in [_play, _save, _share]:
		add_child(button)
	_play.pressed.connect(_leave_for.bind("res://assets/main scene.tscn"))
	_save.pressed.connect(_leave_for.bind("res://assets/game over/game over.tscn"))
	_share.pressed.connect(_share_run)
	share_picture.show_run(_time_words, Stats.power_log)
	studio.render_target_update_mode = SubViewport.UPDATE_ONCE
	_arrived = 1.0 if Calm.is_on else 0.0
	resized.connect(_lay_out)
	_lay_out()
	_ask_for_rank()

func _ask_for_rank() -> void:
	rank_request.timeout = RANK_TIMEOUT
	rank_request.request_completed.connect(_on_rank_answered)
	if rank_request.request(RANK_ADDRESS + str(Stats.current_score)) != OK:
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
	_arrived = minf(1.0, _arrived + delta / ARRIVAL)
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.physical_keycode == KEY_SPACE:
		_leave_for("res://assets/main scene.tscn")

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
	var is_narrow := _is_narrow()
	_scene.wide = size.x / unit
	_scene.margin = 26.0 if is_narrow else 48.0
	_scene.ground = 244.0 if is_narrow else 276.0
	_scene.tower_tall = 42.0 if is_narrow else 44.0
	_scene.trail = 76.0 if is_narrow else 84.0
	var from_right := Vector2(24, 182) if is_narrow else Vector2(34, 212)
	_scene.ship_at = Vector2(_scene.wide - _scene.margin - from_right.x, from_right.y)
	_scene.set_towers(Stats.power_log)
	_place_buttons(unit, is_narrow)

func _place_buttons(unit: float, is_narrow: bool) -> void:
	var left := _scene.margin
	var ink := PixelInk.new(self, unit)
	var save_size := Vector2(roundf(ink.width("Save score", 1.5)) + LINK_EDGE * 2.0, LINK_TALL)
	var share_size := Vector2(roundf(ink.width("Share", 1.5)) + LINK_EDGE * 2.0, LINK_TALL)
	if is_narrow:
		_play.put(Rect2(left, 294, _scene.wide - left * 2.0, PLAY_SIZE.y), unit)
		_save.put(Rect2(Vector2(left - LINK_EDGE, 328), save_size), unit)
		_share.put(Rect2(Vector2(_scene.wide - left - share_size.x + LINK_EDGE, 328), share_size), unit)
		return
	_play.put(Rect2(Vector2(left, 312), PLAY_SIZE), unit)
	_save.put(Rect2(Vector2(left + 176.0 - LINK_EDGE, 312), save_size), unit)
	_share.put(Rect2(Vector2(left + 260.0 - LINK_EDGE, 312), share_size), unit)

func _draw() -> void:
	var ink := PixelInk.new(self, _unit())
	var is_narrow := _is_narrow()
	var left := _scene.margin
	ink.block(Vector2.ZERO, Vector2(_scene.wide, Signs.SCREEN_HEIGHT), EndingScene.GROUND)
	_scene.paint(ink, _arrived, ease(_arrived, 0.4))
	ink.words("You kept the ship up for", Vector2(left, 52 if is_narrow else 58), PALE)
	EndingScene.paint_time(ink, _time_words, Vector2(left - 1.0, 102 if is_narrow else 110), 6.0)
	_draw_play(ink)
	_draw_link(ink, _save, "Save score")
	_draw_link(ink, _share, _share_word)
	if is_narrow:
		ink.words(_score_words, Vector2(left, 280), PixelInk.GOLD)
	else:
		ink.words_until(_score_words, Vector2(_scene.wide - left, 328), PixelInk.GOLD)

func _draw_play(ink: PixelInk) -> void:
	var at := _play.place.position
	var wide := _play.place.size.x
	var key_wide := roundf(ink.width("Space", 1.0)) + 8.0
	var key_at := at + Vector2(wide - key_wide - 8.0, 6)
	ink.block(at + Vector2(0, 3), Vector2(wide, PLAY_SIZE.y), PLAY_SHADE)
	ink.block(at, Vector2(wide, PLAY_SIZE.y), PixelInk.LIGHT_TEAL if _play.is_lit() else PixelInk.TEAL)
	ink.block(at, Vector2(wide, 1.5), PLAY_LIGHT)
	ink.words("Play again", at + Vector2(11, 17), PixelInk.SHADE, 2.0)
	ink.block(key_at + Vector2(0, 1), Vector2(key_wide, 11), PixelInk.KEY_DARK)
	ink.block(key_at, Vector2(key_wide, 10.5), PixelInk.KEY)
	ink.words("Space", key_at + Vector2(4.5, 7.5), PixelInk.STONE, 1.0)

func _draw_link(ink: PixelInk, link: InkButton, word: String) -> void:
	var at := link.place.position + Vector2(LINK_EDGE, 16)
	ink.words(word, at, PixelInk.LIGHT_TEAL if link.is_lit() else Color.WHITE)
	if link.is_lit():
		ink.block(at + Vector2(0, 3), Vector2(roundf(ink.width(word, 1.5)) - 1.0, 1), PixelInk.TEAL)
