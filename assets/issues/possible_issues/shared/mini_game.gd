class_name MiniGame extends Node2D

const SCREEN_HEIGHT: int = 373
const HINT_WIDTH: float = 176.0
const CELL := Vector2(118, 91)
const HERO_OFFSET := Vector2(-31, -36)
const TEAL := Color("25e9b4")
const LIGHT_TEAL := Color("a9f5dc")
const FLAME := [Color("ffe2a0"), Color("ffb547"), Color("ff4d4f")]
const ICE := [Color("f7f8f8"), Color("36b5f5"), Color("a9f5dc")]

## The astronaut climbs into a ship that is smaller than they are.
const INSIDE_ZOOM: float = 0.35
const HURT_TINT := Color(1, 0.3, 0.31, 0.18)

const HERO := {
	"mid": preload("res://assets/astronaut/sprites/mid flight.png"),
	"halt": preload("res://assets/astronaut/sprites/halting.png"),
	"idle": preload("res://assets/astronaut/sprites/idle anim.png"),
}
const HERO_FLAT := {
	"mid": preload("res://assets/issues/possible_issues/shared/sprites/astronaut_mid_flat.png"),
	"halt": preload("res://assets/issues/possible_issues/shared/sprites/astronaut_halt_flat.png"),
	"idle": preload("res://assets/issues/possible_issues/shared/sprites/astronaut_idle_flat.png"),
}
const MOVES := preload("res://assets/issues/possible_issues/shared/sprites/astronaut_moves.png")
const MOVES_FLAT := preload("res://assets/issues/possible_issues/shared/sprites/astronaut_moves_flat.png")
const MOVE_ROWS := {"swing": 0, "dash": 1, "pull": 2, "magnet": 3, "surf": 4, "hit": 5, "win": 6, "dash_up": 7, "dash_down": 8}
const MOVE_CELL := Vector2(84, 84)
const MOVE_OFFSET := Vector2(-45, -35)
const MOVE_FRAMES: int = 4
const MOVE_PACE: float = 8.0
const GLOWS := {
	24: preload("res://assets/HUD/glows/glow_24.png"),
	46: preload("res://assets/HUD/glows/glow_46.png"),
	62: preload("res://assets/HUD/glows/glow_62.png"),
	90: preload("res://assets/issues/possible_issues/shared/sprites/glow_90.png"),
	130: preload("res://assets/issues/possible_issues/shared/sprites/glow_130.png"),
}
const ROCKS := [
	preload("res://assets/issues/possible_issues/shared/sprites/rock_1.png"),
	preload("res://assets/issues/possible_issues/shared/sprites/rock_2.png"),
	preload("res://assets/issues/possible_issues/shared/sprites/rock_3.png"),
	preload("res://assets/issues/possible_issues/shared/sprites/rock_4.png"),
]
const FIRES := [
	preload("res://assets/debris/textures/fire asteroid 1.png"),
	preload("res://assets/debris/textures/fire asteroid 2.png"),
]
const ROCK_PIECES := preload("res://assets/issues/possible_issues/shared/sprites/rock_break.png")
const EXPLOSION := preload("res://assets/issues/possible_issues/barrel invader/barrels/explosion.png")
const NUKE_EXPLOSION := preload("res://assets/issues/possible_issues/barrel invader/barrels/nuke explosion.png")
const PLUS := preload("res://assets/HUD/health sign.png")
const MINUS := preload("res://assets/HUD/health decline sign.png")
const MOUSE := preload("res://assets/issues/possible_issues/shared/sprites/mouse.png")
const FONT := preload("res://fonts/munro-small.ttf")
const FONT_PIXELS: int = 10

const SOUNDS := {
	"smash": preload("res://assets/issues/possible_issues/tempest/assets/sfx/sfx_enemy_destroyed.wav"),
	"hurt": preload("res://assets/issues/possible_issues/tempest/assets/sfx/sfx_health_decreased.wav"),
	"move": preload("res://assets/issues/possible_issues/tempest/assets/sfx/sfx_move.wav"),
	"launch": preload("res://assets/issues/possible_issues/tempest/assets/sfx/sfx_shoot.wav"),
	"finish": preload("res://assets/issues/possible_issues/tempest/assets/sfx/sfx_win.wav"),
	"upgrade": preload("res://assets/issues/possible_issues/tempest/assets/sfx/sfx_new_arena.wav"),
	"blast": preload("res://assets/issues/possible_issues/barrel invader/barrels/tnt/tntexplode.mp3"),
	"empty": preload("res://assets/issues/possible_issues/shared/mismatch.ogg"),
}

enum Phase { WAITING, READY, PLAYING, FINISHED, CLOSED }

@export var duration: float = 45.0
@export var mistake_cost: int = 4
## From the furthest to the nearest.
@export var backdrop: Array[Texture2D] = []
@export var backdrop_speed: float = Place.NEAR_SPEED
@export var mote_color := Color("a9f5dc")
@export var mote_wind := Vector2(-6, 5)

@onready var issue: Issue = get_parent()
@onready var countdown: IssueCountdown = $"../Countdown"

var phase: Phase = Phase.WAITING
var size: Vector2 = Vector2(512, SCREEN_HEIGHT)
var clock: float = 0.0
var played: float = 0.0
var finished_for: float = 0.0
var safe_for: float = 0.0
var hurt_for: float = 0.0
var shake: float = 0.0
var view_x: float = 0.0
var level: int = 0
var power_won: int = 0
var power_lost: int = 0
var did_well: bool = false
var mistakes: int = 0
var bonus_for: float = 0.0
var bonus_top: float = 40.0
var good_round: float = 2.0
var first_press_only_starts: bool = false
var holding: bool = false
var effects_volume: float = 0.0
var broken_rock: Texture2D = ROCK_PIECES
var pointer: Vector2 = Vector2.ZERO

var _viewport := SubViewport.new()
var _canvas := Node2D.new()
var _picture := Sprite2D.new()
var _font: FontFile
var _players: Array[AudioStreamPlayer] = []
var _sparks: Array[Dictionary] = []
var _bursts: Array[Dictionary] = []
var _signs: Array[Dictionary] = []

func _ready() -> void:
	_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_viewport.disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_viewport.add_child(_canvas)
	add_child(_viewport)
	_picture.texture = _viewport.get_texture()
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_picture)
	_canvas.draw.connect(_paint)

	_font = FONT.duplicate()
	_font.clear_cache()
	_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED

	for i in 6:
		var player := AudioStreamPlayer.new()
		player.bus = &"Sound FX"
		add_child(player)
		_players.append(player)

	level = issue.level()
	issue.issue_opened.connect(_open)
	issue.issue_started.connect(_start)
	issue.issue_closed.connect(_close)
	countdown.issue_countdown_finished.connect(_finish)
	set_process(false)

func _open() -> void:
	if issue.game_manager:
		issue.game_manager.ship_health.on_health_change.connect(_on_power_change)
	_fit_screen()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	phase = Phase.READY
	issue.wait_to_start()
	countdown.countdown.visible = true
	countdown.countdown.text = "%02d:%02d" % [int(duration / 60), int(duration) % 60]
	setup()
	set_process(true)

func _close() -> void:
	phase = Phase.CLOSED
	countdown.timer.stop()
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	set_process(false)

func _on_power_change(_old_power: float, new_power: float) -> void:
	if new_power <= 0 and phase in [Phase.READY, Phase.PLAYING]:
		issue.issue_failed.emit()

func _finish() -> void:
	if phase != Phase.PLAYING:
		return
	phase = Phase.FINISHED
	holding = false
	on_finish()
	did_well = power_won > 0 and power_won >= power_lost * good_round
	issue.finish(did_well, result_words())
	if did_well:
		sound("finish")
		on_good_finish()

func _fit_screen() -> void:
	var window := get_viewport_rect().size
	var zoom := window.y / SCREEN_HEIGHT
	size = Vector2(ceilf(window.x / zoom), SCREEN_HEIGHT)
	_viewport.size = Vector2i(size)
	_picture.scale = Vector2(zoom, zoom)

func _read_mouse() -> void:
	pointer = get_viewport().get_mouse_position() / _picture.scale.x
	if phase not in [Phase.READY, Phase.PLAYING]:
		return
	if Input.is_action_just_pressed("fire_cannon") and not get_viewport().gui_get_hovered_control() is BaseButton:
		press()
	if holding and not Input.is_action_pressed("fire_cannon"):
		release()

func _process(delta: float) -> void:
	_fit_screen()
	_read_mouse()
	advance(minf(delta, 0.05))
	_picture.position = nudge()
	_canvas.queue_redraw()

func advance(delta: float) -> void:
	clock += delta
	shake = maxf(0.0, shake - delta * 4.0)
	_move_effects(delta)
	if phase == Phase.FINISHED:
		finished_for += delta
		issue.result_place = result_place()
		if finished_for > Issue.RESULT_TIME:
			phase = Phase.CLOSED
			issue.issue_resolved.emit()
		return
	if phase == Phase.READY:
		idle(delta)
		return
	if phase != Phase.PLAYING:
		return
	played += delta
	safe_for = maxf(0.0, safe_for - delta)
	hurt_for = maxf(0.0, hurt_for - delta)
	bonus_for = maxf(0.0, bonus_for - delta)
	play(delta)

func begin() -> void:
	issue.start()

func _start() -> void:
	if phase != Phase.READY:
		return
	phase = Phase.PLAYING
	countdown.start_game_countdown(duration)
	if issue.hero_place.is_finite() and not Calm.is_on:
		var landed := issue.hero_place + Vector2(view_x, 0)
		ring(landed, 46, LIGHT_TEAL)
		sparks(landed, 12, ICE, 40)
	on_start()

func press() -> void:
	holding = true
	var was_waiting := phase == Phase.READY
	begin()
	if not (was_waiting and first_press_only_starts):
		on_press()

func release() -> void:
	if not holding:
		return
	holding = false
	on_release()

func reward(power: int, at: Vector2) -> void:
	power_won += power
	issue.give_power(power)
	for i in mini(power, 5):
		_signs.append({"texture": PLUS, "at": at + Vector2(randf_range(-26, 26), randf_range(-34, -8)), "age": 0.0})

func bonus(power: int, title: String, at: Vector2) -> void:
	bonus_for = 1.1
	reward(power, at)
	sound("upgrade", 1.4, -6.0)
	issue.bonus_won.emit()
	var place := to_screen(at) + Vector2(108, -34)
	if place.x > size.x - 90:
		place.x = to_screen(at).x - 108
	place = place.clamp(Vector2(90, bonus_top), size - Vector2(90, 40))
	issue.issue_noted.emit(title, place, PixelInk.GOLD, 2.0, false)
	issue.issue_noted.emit("+%d%% bonus" % power, place + Vector2(0, 17), Color("ffe2a0"), 1.5, false)

func paint_bonus(at: Vector2) -> void:
	if bonus_for <= 0.0:
		return
	var strength := minf(1.0, bonus_for * 3.0)
	dashed_circle(at, 58, Color(PixelInk.GOLD, strength))

func mistake(at: Vector2, protection: float = 1.6) -> void:
	safe_for = protection
	hurt_for = 0.35
	shake = 1.0
	mistakes += 1
	sound("hurt")
	if issue.spend_fuse(to_screen(at) - Vector2(0, 44)):
		return
	power_lost += mistake_cost
	issue.take_power(mistake_cost)
	_signs.append({"texture": MINUS, "at": at + Vector2(-42, -40), "age": 0.0})

func sound(sound_name: String, pitch: float = 1.0, volume: float = 0.0) -> void:
	for player in _players:
		if player.playing:
			continue
		player.stream = SOUNDS[sound_name]
		player.pitch_scale = pitch
		player.volume_db = volume + effects_volume
		player.play()
		return

func by_level(values: Array) -> Variant:
	return values[level]

func nudge() -> Vector2:
	if Calm.is_on:
		return Vector2.ZERO
	return Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * 14.0

func setup() -> void: pass
func on_start() -> void: pass
func idle(_delta: float) -> void: pass
func play(_delta: float) -> void: pass
func on_press() -> void: pass
func on_release() -> void: pass
func on_finish() -> void: pass
func on_good_finish() -> void: pass
func paint() -> void: pass
func result_words() -> String: return ""
func result_place() -> Vector2: return Vector2.INF

func sparks(at: Vector2, count: int, colors: Array, reach: float) -> void:
	for i in count:
		_sparks.append({
			"at": at,
			"speed": Vector2.from_angle(randf() * TAU) * randf_range(0.3, 1.0) * reach * 3.0,
			"color": colors.pick_random(),
			"side": randi_range(1, 3),
			"age": 0.0,
			"life": randf_range(0.3, 0.6),
		})

func explosion(at: Vector2, texture: Texture2D = EXPLOSION, zoom: float = 1.0) -> void:
	var first := 2 if texture == NUKE_EXPLOSION else 0
	_bursts.append({"texture": texture, "at": at, "frames": 10, "cell": Vector2(texture.get_width() / 10.0, texture.get_height()), "zoom": zoom, "age": first * 0.045, "life": 0.45, "turn": 0.0})

func rock_pieces(at: Vector2, zoom: float = 1.4) -> void:
	_bursts.append({"texture": broken_rock, "at": at, "frames": 3, "cell": Vector2(64, 64), "zoom": zoom, "age": 0.0, "life": 0.4, "turn": randf() * TAU})
	sparks(at, 10, [Color("cbdbfc"), Color("2684ce"), LIGHT_TEAL], 46)

func ring(at: Vector2, radius: float, color: Color, width: float = 2.0) -> void:
	_bursts.append({"at": at, "radius": radius, "color": color, "width": width, "age": 0.0, "life": 0.4})

func _move_effects(delta: float) -> void:
	for spark in _sparks:
		spark.age += delta
		spark.at += spark.speed * delta
		spark.speed *= pow(0.03, delta)
	for burst in _bursts:
		burst.age += delta
	for mark in _signs:
		mark.age += delta
		mark.at.y -= 26.0 * delta
	_sparks = _sparks.filter(func(spark): return spark.age < spark.life)
	_bursts = _bursts.filter(func(burst): return burst.age < burst.life)
	_signs = _signs.filter(func(mark): return mark.age < 0.8)

func _paint() -> void:
	if phase == Phase.WAITING:
		return
	paint_sky()
	paint()

func paint_sky() -> void:
	Place.draw(_canvas, size, backdrop, view_x, backdrop_speed)
	Place.draw_motes(_canvas, size, clock, view_x, mote_color, mote_wind)

func paint_effects() -> void:
	for burst in _bursts:
		var progress: float = burst.age / burst.life
		if burst.has("radius"):
			var color := Color(burst.color, burst.color.a * (1.0 - progress))
			_canvas.draw_arc(to_screen(burst.at), burst.radius * (0.35 + 0.65 * sqrt(progress)), 0, TAU, 64, color, burst.width)
			continue
		var frame := mini(int(progress * burst.frames), burst.frames - 1)
		sprite(burst.texture, Rect2(Vector2(frame * burst.cell.x, 0), burst.cell), burst.at, burst.turn, Color.WHITE, burst.zoom)
	for spark in _sparks:
		var fade: float = 1.0 - spark.age / spark.life
		_canvas.draw_rect(Rect2(to_screen(spark.at).round(), Vector2(spark.side, spark.side)), Color(spark.color, fade))
	for mark in _signs:
		var alpha := clampf((0.8 - mark.age) * 3.0, 0.0, 1.0)
		glow(mark.at, 24, TEAL if mark.texture == PLUS else Color("ff4d4f"), 0.5 * alpha)
		_canvas.draw_texture(mark.texture, (to_screen(mark.at) - Vector2(6, 6)).round(), Color(1, 1, 1, alpha))

func to_screen(at: Vector2) -> Vector2:
	return at - Vector2(view_x, 0)

func sprite(texture: Texture2D, region: Rect2, at: Vector2, turn: float = 0.0, tint: Color = Color.WHITE, zoom: float = 1.0, flip: bool = false) -> void:
	_canvas.draw_set_transform(to_screen(at).round(), turn, Vector2(-zoom if flip else zoom, zoom))
	_canvas.draw_texture_rect_region(texture, Rect2(-(region.size / 2.0).floor(), region.size), region, tint)
	_canvas.draw_set_transform(Vector2.ZERO)

func glow(at: Vector2, radius: int, color: Color, strength: float) -> void:
	_canvas.draw_texture(GLOWS[radius], (to_screen(at) - Vector2(radius, radius)).round(), Color(color, strength))

func hero(pose: String, frame: int, at: Vector2, turn: float = 0.0, flip: bool = false, alpha: float = 1.0) -> void:
	issue.hero_place = to_screen(at)
	if issue.is_hero_flying_in():
		return
	_hero_cell(HERO[pose], frame, at, turn, flip, Color(1, 1, 1, alpha))
	if hurt_for > 0.0:
		_hero_cell(HERO_FLAT[pose], frame, at, turn, flip, HURT_TINT)

func hero_shadow(pose: String, frame: int, at: Vector2, turn: float, flip: bool, color: Color) -> void:
	_hero_cell(HERO_FLAT[pose], frame, at, turn, flip, color)

## A move that keeps going, such as swinging or walking.
func hero_move(move: String, at: Vector2, turn: float = 0.0, flip: bool = false, alpha: float = 1.0) -> void:
	issue.hero_place = to_screen(at)
	if issue.is_hero_flying_in():
		return
	_move_cell(MOVES, move, at, turn, flip, Color(1, 1, 1, alpha))
	if hurt_for > 0.0:
		_move_cell(MOVES_FLAT, move, at, turn, flip, HURT_TINT)

func hero_move_shadow(move: String, at: Vector2, turn: float, flip: bool, color: Color) -> void:
	_move_cell(MOVES_FLAT, move, at, turn, flip, color)

func _move_cell(texture: Texture2D, move: String, at: Vector2, turn: float, flip: bool, tint: Color) -> void:
	var cell := Vector2(int(clock * MOVE_PACE) % MOVE_FRAMES, MOVE_ROWS[move]) * MOVE_CELL
	_draw_hero(texture, Rect2(MOVE_OFFSET, MOVE_CELL), Rect2(cell, MOVE_CELL), at, turn, flip, tint)

func _hero_cell(texture: Texture2D, frame: int, at: Vector2, turn: float, flip: bool, tint: Color) -> void:
	_draw_hero(texture, Rect2(HERO_OFFSET, CELL), Rect2(Vector2(frame * CELL.x, 0), CELL), at, turn, flip, tint)

func _draw_hero(texture: Texture2D, place: Rect2, cell: Rect2, at: Vector2, turn: float, flip: bool, tint: Color) -> void:
	_canvas.draw_set_transform(to_screen(at).round(), turn, Vector2(-1 if flip else 1, 1))
	_canvas.draw_texture_rect_region(texture, place, cell, tint)
	_canvas.draw_set_transform(Vector2.ZERO)

func rock(kind: int, at: Vector2, turn: float) -> void:
	sprite(ROCKS[kind % ROCKS.size()], Rect2(0, 0, 64, 64), at, turn)

func fire(at: Vector2, heading: float, seed_value: float) -> void:
	var frame := int(clock * 10.0 + seed_value * 7.0) % 7
	glow(at, 46, Color("ff4d4f"), 0.4)
	sprite(FIRES[int(seed_value * 10.0) % 2], Rect2(frame * 64, 0, 64, 64), at, heading + PI * 1.25)

func corners(at: Vector2, half: Vector2, color: Color = LIGHT_TEAL) -> void:
	var middle := to_screen(at).round()
	for x_side in [-1, 1]:
		for y_side in [-1, 1]:
			var corner := middle + half * Vector2(x_side, y_side)
			_canvas.draw_rect(Rect2(corner.x - (5 if x_side > 0 else 0), corner.y, 7, 2), color)
			_canvas.draw_rect(Rect2(corner.x, corner.y - (5 if y_side > 0 else 0), 2, 7), color)

func dashed_circle(at: Vector2, radius: float, color: Color = Color(LIGHT_TEAL, 0.75)) -> void:
	for i in 24:
		var start := i * TAU / 24.0 + clock
		_canvas.draw_arc(to_screen(at), radius, start, start + TAU / 44.0, 5, color, 1.0)

func board_ship(at: Vector2) -> void:
	issue.hero_place = to_screen(at)
	issue.hero_zoom = INSIDE_ZOOM

func hint(at: Vector2, rows: Array) -> void:
	issue.show_how(rows, MOUSE)
	if issue.is_hero_flying_in():
		return
	var start := to_screen(at).round()
	if start.x + HINT_WIDTH > size.x:
		start = Vector2(roundf((size.x - HINT_WIDTH) / 2.0) + 16, start.y + 84)
	for i in rows.size():
		var top := start + Vector2(0, i * 30)
		_canvas.draw_texture_rect_region(MOUSE, Rect2(top, Vector2(14, 20)), Rect2(14 if rows[i][0] else 0, 0, 14, 20))
		words(rows[i][1], top + Vector2(22, 16), Color("cbdbfc"))

func words(text: String, at: Vector2, color: Color, centered: bool = false, zoom: int = 2) -> void:
	var left := at
	var font_size := FONT_PIXELS * zoom
	if centered:
		left.x -= _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x / 2.0
	left = left.round()
	for offset in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		_canvas.draw_string(_font, left + offset * zoom, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("070918"))
	_canvas.draw_string(_font, left, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func below_hero(at: Vector2) -> Vector2:
	var place := to_screen(at) + Vector2(0, 84)
	if place.y > size.y - 44:
		place.y -= 166
	return place

func score_words(amount: String, mistake_name: String, many: String = mistake_name + "s") -> String:
	if not did_well and mistakes > 0:
		return Issue.count_of(mistakes, mistake_name, many)
	return "%s, %s" % [amount, Issue.count_of(mistakes, mistake_name, many) if mistakes > 0 else "no " + many]

func celebrating() -> bool:
	return phase == Phase.FINISHED and did_well

func celebrate(at: Vector2) -> void:
	for offset in [Vector2(-64, -14), Vector2(-46, -46), Vector2(62, -40), Vector2(80, -6), Vector2(-58, 32), Vector2(72, 36)]:
		_signs.append({"texture": PLUS, "at": at + offset, "age": -0.5})
