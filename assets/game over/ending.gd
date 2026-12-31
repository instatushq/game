class_name Ending extends Control

## The end of a run: how long the ship stayed up, and a way to play again, save the score or share it.
## The best players of the month see their place written in the sky instead.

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
@onready var studio: SubViewport = $Studio
@onready var share_picture: SharePicture = $Studio/SharePicture

var _scene := EndingScene.new()
var _sky: SkyScene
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
	_scene.nose_hit.connect(Music.get_node("AstronautVoice").say.bind(&"crushed"))
	share_picture.show_run(_up_for)
	studio.render_target_update_mode = SubViewport.UPDATE_ONCE
	if Calm.is_on:
		_scene.rest()
	resized.connect(_lay_out)
	Stats.ask_for_place()
	if Stats.is_asking_for_place:
		Stats.place_answered.connect(_on_late_place, CONNECT_ONE_SHOT)
	else:
		_show_place()
	_lay_out()

func _on_late_place() -> void:
	if _is_top_place():
		transitions.transition(_show_place, TransitionScreen.TransitionPoint.MIDDLE)
	else:
		_show_place()

func _is_top_place() -> bool:
	return Stats.current_score > 0 and Stats.place > GameStats.NO_PLACE and Stats.place <= SkyScene.LAST_PLACE

func _show_place() -> void:
	_score_words = "%d XP" % Stats.current_score
	if _is_top_place():
		_open_sky()
	elif Stats.place > GameStats.NO_PLACE:
		_score_words += ", %d%s place" % [Stats.place, Rank.get_ordinal_suffix(Stats.place)]

func _open_sky() -> void:
	_sky = SkyScene.new(Stats.place)
	if Calm.is_on:
		_sky.skip()
	share_picture.show_place(Stats.place, _up_for)
	studio.render_target_update_mode = SubViewport.UPDATE_ONCE
	Music.get_node("AstronautVoice").say(&"win")
	_lay_out()

func _process(delta: float) -> void:
	queue_redraw()
	if Calm.is_on:
		return
	if _sky != null:
		_sky.advance(delta)
	else:
		_scene.advance(delta, _play.is_lit())

func _skip() -> void:
	if _sky != null:
		_sky.skip()
	else:
		_scene.skip()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.physical_keycode == KEY_SPACE:
		_leave_for("res://assets/main scene.tscn")
	else:
		_skip()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		_skip()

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
	if _sky != null:
		_lay_out_sky(wide, is_narrow)
	_place_buttons(unit, is_narrow)

func _lay_out_sky(wide: float, is_narrow: bool) -> void:
	_sky.wide = wide
	_sky.margin = _margin
	_sky.zoom = SMALL_SCENE_ZOOM if is_narrow else 1.0
	_sky.ground = 244.0 if is_narrow else 292.0
	_sky.top = 56.0 if is_narrow else 46.0
	_sky.most_block = 12.0 if is_narrow else 24.0
	_sky.lay_out()

func _sun_at(wide: float) -> float:
	if wide < SMALL:
		return roundf(_scene.wide / 2.0 + 32.0)
	var beside_words := _margin + LEAST_TIME_WIDE + EndingScene.RADIUS
	return roundf(minf(wide - SUN_EDGE, maxf(wide * SUN_SHARE, beside_words)))

## The wide button is the one that matters most here: playing again, or showing off a top place.
func _place_buttons(unit: float, is_narrow: bool) -> void:
	var main := _play if _sky == null else _share
	var last := _share if _sky == null else _play
	var last_size := _link_size(_share_word if _sky == null else "Play again", unit)
	var save_size := _link_size("Save score", unit)
	if is_narrow:
		main.put(Rect2(_margin, 294, size.x / unit - _margin * 2.0, PLAY_SIZE.y), unit)
		_save.put(Rect2(Vector2(_margin - LINK_EDGE, 328), save_size), unit)
		last.put(Rect2(Vector2(size.x / unit - _margin - last_size.x + LINK_EDGE, 328), last_size), unit)
		return
	main.put(Rect2(Vector2(_margin, 326), PLAY_SIZE), unit)
	_save.put(Rect2(Vector2(_margin + 176.0 - LINK_EDGE, 326), save_size), unit)
	last.put(Rect2(Vector2(_margin + 260.0 - LINK_EDGE, 326), last_size), unit)

func _link_size(word: String, unit: float) -> Vector2:
	return Vector2(roundf(PixelInk.new(self, unit).width(word, 1.5)) + LINK_EDGE * 2.0, LINK_TALL)

func _draw() -> void:
	if _sky != null:
		_draw_sky()
	else:
		_draw_run()

func _draw_sky() -> void:
	var ink := PixelInk.new(self, _unit())
	var wide := size.x / _unit()
	var is_narrow := _is_narrow()
	_sky.paint(ink, Signs.SCREEN_HEIGHT)
	_draw_main(ink, _share, _share_word)
	_draw_link(ink, _save, "Save score")
	_draw_link(ink, _play, "Play again")
	if not _sky.can_read_words():
		return
	var words := "Place in %s" % RaceMonth.name_of(RaceMonth.current())
	var time := RunTime.words_of(_up_for)
	if is_narrow:
		ink.words(words, Vector2(_margin, _sky.words_bottom() + 28.0), Color.WHITE, 2.0)
		ink.words(time, Vector2(_margin, _sky.words_bottom() + 48.0), PixelInk.GOLD, 2.0)
		ink.words(_score_words, Vector2(_margin, 280), PixelInk.GOLD)
		return
	ink.words(words, Vector2(_margin, 241), Color.WHITE, 2.5)
	ink.words(time, Vector2(_margin + ink.width(words, 2.5) + 18.0, 241), PixelInk.GOLD, 2.5)
	ink.words_until(_score_words, Vector2(wide - _margin, 342), PixelInk.GOLD)

func _draw_run() -> void:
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
	_draw_main(ink, _play, "Play again", "Space")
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

func _draw_main(ink: PixelInk, button: InkButton, word: String, key: String = "") -> void:
	var at := button.place.position
	var wide := button.place.size.x
	ink.block(at + Vector2(0, 3), Vector2(wide, PLAY_SIZE.y), PLAY_SHADE)
	ink.block(at, Vector2(wide, PLAY_SIZE.y), PixelInk.LIGHT_TEAL if button.is_lit() else PixelInk.TEAL)
	ink.block(at, Vector2(wide, 1.5), PLAY_LIGHT)
	ink.words(word, at + Vector2(11, 17), PixelInk.SHADE, 2.0)
	if key == "" or _is_narrow():
		return
	var key_wide := roundf(ink.width(key, 1.0)) + 8.0
	var key_at := at + Vector2(wide - key_wide - 8.0, 6)
	ink.block(key_at + Vector2(0, 1), Vector2(key_wide, 11), PixelInk.KEY_DARK)
	ink.block(key_at, Vector2(key_wide, 10.5), PixelInk.KEY)
	ink.words(key, key_at + Vector2(4.5, 7.5), PixelInk.STONE, 1.0)

func _draw_link(ink: PixelInk, link: InkButton, word: String) -> void:
	var at := link.place.position + Vector2(LINK_EDGE, 16)
	ink.words(word, at, PixelInk.LIGHT_TEAL if link.is_lit() else Color.WHITE)
	if link.is_lit():
		ink.block(at + Vector2(0, 3), Vector2(roundf(ink.width(word, 1.5)) - 1.0, 1), PixelInk.TEAL)
