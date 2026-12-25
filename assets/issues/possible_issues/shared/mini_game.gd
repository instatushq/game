class_name MiniGame extends Node2D

const SCREEN_HEIGHT: int = 373
const HINT_WIDTH: float = 176.0
const CELL := Vector2(118, 91)
const HERO_OFFSET := Vector2(-31, -36)
const TEAL := Color("38e0c8")
const LIGHT_TEAL := Color("8dfff0")
const FLAME := [Color("ffcf3f"), Color("ff8a3f"), Color("ff5a5a")]
const ICE := [Color("eaffff"), Color("58d8ff"), Color("8dfff0")]

const HERO := {
	"mid": preload("res://assets/astronaut/sprites/mid flight.png"),
	"halt": preload("res://assets/astronaut/sprites/halting.png"),
	"idle": preload("res://assets/astronaut/sprites/idle anim.png"),
	"up": preload("res://assets/astronaut/sprites/up.png"),
}
const HERO_FLAT := {
	"mid": preload("res://assets/issues/possible_issues/shared/sprites/astronaut_mid_flat.png"),
	"halt": preload("res://assets/issues/possible_issues/shared/sprites/astronaut_halt_flat.png"),
	"idle": preload("res://assets/issues/possible_issues/shared/sprites/astronaut_idle_flat.png"),
	"up": preload("res://assets/issues/possible_issues/shared/sprites/astronaut_up_flat.png"),
}
const GLOWS := {
	24: preload("res://assets/issues/possible_issues/shared/sprites/glow_24.png"),
	46: preload("res://assets/issues/possible_issues/shared/sprites/glow_46.png"),
	62: preload("res://assets/issues/possible_issues/shared/sprites/glow_62.png"),
	90: preload("res://assets/issues/possible_issues/shared/sprites/glow_90.png"),
	130: preload("res://assets/issues/possible_issues/shared/sprites/glow_130.png"),
}
const ROCKS := [
	preload("res://assets/issues/possible_issues/tempest/assets/asteroid_1.png"),
	preload("res://assets/issues/possible_issues/tempest/assets/asteroid_2.png"),
	preload("res://assets/issues/possible_issues/tempest/assets/asteroid_3.png"),
	preload("res://assets/issues/possible_issues/tempest/assets/asteroid_4.png"),
]
const FIRES := [
	preload("res://assets/debris/textures/fire asteroid 1.png"),
	preload("res://assets/debris/textures/fire asteroid 2.png"),
]
const ROCK_PIECES := preload("res://assets/issues/possible_issues/tempest/assets/asteroid_break.png")
const EXPLOSION := preload("res://assets/issues/possible_issues/barrel invader/barrels/explosion.png")
const NUKE_EXPLOSION := preload("res://assets/issues/possible_issues/barrel invader/barrels/nuke explosion.png")
const PLUS := preload("res://assets/HUD/health sign.png")
const MINUS := preload("res://assets/HUD/health decline sign.png")
const SKY := preload("res://assets/issues/possible_issues/shared/sprites/sky.png")
const NEBULA := preload("res://assets/environment/backgrounds/galaxy1.png")
const STARS := preload("res://assets/environment/backgrounds/stars/stars & big starst.png")
const MOUSE := preload("res://assets/issues/possible_issues/shared/sprites/mouse.png")
const FONT := preload("res://fonts/munro-small.ttf")

const SOUNDS := {
	"smash": preload("res://assets/issues/possible_issues/tempest/assets/sfx/sfx_enemy_destroyed.wav"),
	"hurt": preload("res://assets/issues/possible_issues/tempest/assets/sfx/sfx_health_decreased.wav"),
	"move": preload("res://assets/issues/possible_issues/tempest/assets/sfx/sfx_move.wav"),
	"launch": preload("res://assets/issues/possible_issues/tempest/assets/sfx/sfx_shoot.wav"),
	"finish": preload("res://assets/issues/possible_issues/tempest/assets/sfx/sfx_win.wav"),
	"upgrade": preload("res://assets/issues/possible_issues/tempest/assets/sfx/sfx_new_arena.wav"),
	"blast": preload("res://assets/issues/possible_issues/barrel invader/barrels/tnt/tntexplode.mp3"),
	"empty": preload("res://assets/issues/possible_issues/color match/mismatch.ogg"),
}

enum Phase { WAITING, READY, PLAYING, FINISHED, CLOSED }

@export var duration: float = 45.0
@export var nebula_offset: Vector2 = Vector2(-60, -115)
@export var mistake_cost: int = 4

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
var holding: bool = false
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
	_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED

	for i in 6:
		var player := AudioStreamPlayer.new()
		player.bus = &"Sound FX"
		add_child(player)
		_players.append(player)

	level = DifficultyManager.current_difficulty
	issue.issue_opened.connect(_open)
	issue.issue_closed.connect(_close)
	countdown.issue_countdown_finished.connect(_finish)
	set_process(false)

func _open() -> void:
	if issue.game_manager:
		issue.game_manager.ship_health.on_health_change.connect(_on_power_change)
	_fit_screen()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	phase = Phase.READY
	issue.is_waiting = true
	countdown.countdown.visible = true
	countdown.countdown.text = "%02d:%02d" % [int(duration / 60), int(duration) % 60]
	setup()
	set_process(true)

func _close() -> void:
	phase = Phase.CLOSED
	issue.is_waiting = false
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
	if phase != Phase.READY:
		return
	phase = Phase.PLAYING
	issue.is_waiting = false
	countdown.start_game_countdown(duration)

func press() -> void:
	holding = true
	begin()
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
	var place := to_screen(at) + Vector2(108, -34)
	if place.x > size.x - 90:
		place.x = to_screen(at).x - 108
	place = place.clamp(Vector2(90, bonus_top), size - Vector2(90, 40))
	issue.issue_noted.emit(title, place, PixelInk.GOLD, 2.0, false)
	issue.issue_noted.emit("+%d%% bonus" % power, place + Vector2(0, 17), Color("ffe9a8"), 1.5, false)

func paint_bonus(at: Vector2) -> void:
	if bonus_for <= 0.0:
		return
	var strength := minf(1.0, bonus_for * 3.0)
	glow(at, 90, Color("ffb52e"), 0.35 * strength)
	dashed_circle(at, 58, Color(PixelInk.GOLD, 0.9 * strength))

func mistake(at: Vector2, protection: float = 1.6) -> void:
	safe_for = protection
	hurt_for = 0.35
	shake = 1.0
	power_lost += mistake_cost
	mistakes += 1
	issue.take_power(mistake_cost)
	_signs.append({"texture": MINUS, "at": at + Vector2(-42, -40), "age": 0.0})
	sound("hurt")

func sound(sound_name: String, pitch: float = 1.0, volume: float = 0.0) -> void:
	for player in _players:
		if player.playing:
			continue
		player.stream = SOUNDS[sound_name]
		player.pitch_scale = pitch
		player.volume_db = volume
		player.play()
		return

func by_level(values: Array) -> Variant:
	return values[level]

func nudge() -> Vector2:
	return Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * 14.0

func setup() -> void: pass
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
	_bursts.append({"texture": ROCK_PIECES, "at": at, "frames": 3, "cell": Vector2(64, 64), "zoom": zoom, "age": 0.0, "life": 0.4, "turn": randf() * TAU, "tint": Color(2, 2, 2)})
	sparks(at, 10, [Color("d6d0ea"), Color("8f86a8"), LIGHT_TEAL], 46)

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
	paint_sky()
	paint()

func paint_sky() -> void:
	var x := 0.0
	while x < size.x:
		_canvas.draw_texture(SKY, Vector2(x, 0))
		x += SKY.get_width()
	var nebula_x := fposmod(nebula_offset.x - view_x * 0.08 + NEBULA.get_width(), 960.0) - NEBULA.get_width()
	for i in 2:
		_canvas.draw_texture(NEBULA, Vector2(roundf(nebula_x + i * 960.0), nebula_offset.y), Color(1, 1, 1, 0.6))
	for row in 2:
		var stars_x := -fposmod(view_x * 0.14 + row * 90.0, 304.0)
		var tile := int(floorf((view_x * 0.14 + row * 90.0) / 304.0))
		while stars_x < size.x:
			_canvas.draw_texture_rect_region(STARS, Rect2(roundf(stars_x), row * 200 - 20, 304, 216), Rect2(posmod(tile + row, 4) * 304, 0, 304, 216))
			stars_x += 304.0
			tile += 1
	_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.016, 0.059, 0.62))
	for i in 70:
		var star_x := fposmod(i * 137.5 - view_x * 0.22, size.x)
		var star_y := fposmod(i * 91.7 + i * i * 3.1, size.y)
		var twinkle := 0.3 + 0.3 * absf(sin(clock * 0.8 + i))
		_canvas.draw_rect(Rect2(floorf(star_x), floorf(star_y), 1, 1), Color([Color("8fb4ff"), Color.WHITE, Color("7fe9e0")][i % 3], twinkle))

func paint_effects() -> void:
	for burst in _bursts:
		var progress: float = burst.age / burst.life
		if burst.has("radius"):
			var color := Color(burst.color, burst.color.a * (1.0 - progress))
			_canvas.draw_arc(to_screen(burst.at), burst.radius * (0.35 + 0.65 * sqrt(progress)), 0, TAU, 64, color, burst.width)
			continue
		var frame := mini(int(progress * burst.frames), burst.frames - 1)
		sprite(burst.texture, Rect2(Vector2(frame * burst.cell.x, 0), burst.cell), burst.at, burst.turn, burst.get("tint", Color.WHITE), burst.zoom)
	for spark in _sparks:
		var fade: float = 1.0 - spark.age / spark.life
		_canvas.draw_rect(Rect2(to_screen(spark.at).round(), Vector2(spark.side, spark.side)), Color(spark.color, fade))
	for mark in _signs:
		var alpha := clampf((0.8 - mark.age) * 3.0, 0.0, 1.0)
		glow(mark.at, 24, TEAL if mark.texture == PLUS else Color("ff3b4e"), 0.5 * alpha)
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
	_hero_cell(HERO[pose], frame, at, turn, flip, Color(1, 1, 1, alpha))
	if hurt_for > 0.0:
		_hero_cell(HERO_FLAT[pose], frame, at, turn, flip, Color(1, 0.35, 0.41, 0.45))

func hero_shadow(pose: String, frame: int, at: Vector2, turn: float, flip: bool, color: Color) -> void:
	_hero_cell(HERO_FLAT[pose], frame, at, turn, flip, color)

func _hero_cell(texture: Texture2D, frame: int, at: Vector2, turn: float, flip: bool, tint: Color) -> void:
	_canvas.draw_set_transform(to_screen(at).round(), turn, Vector2(-1 if flip else 1, 1))
	_canvas.draw_texture_rect_region(texture, Rect2(HERO_OFFSET, CELL), Rect2(Vector2(frame * CELL.x, 0), CELL), tint)
	_canvas.draw_set_transform(Vector2.ZERO)

func rock(kind: int, at: Vector2, turn: float) -> void:
	sprite(ROCKS[kind % ROCKS.size()], Rect2(0, 0, 64, 64), at, turn, Color(1.75, 1.75, 1.75))

func fire(at: Vector2, heading: float, seed_value: float) -> void:
	var frame := int(clock * 10.0 + seed_value * 7.0) % 7
	glow(at, 46, Color("ff7a2f"), 0.4)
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

func cable(from: Vector2, to: Vector2, strength: float = 1.0) -> void:
	var start := to_screen(from).round()
	var end := to_screen(to).round()
	_canvas.draw_line(start, end, Color(0.1, 0.56, 0.58, 0.35 * strength), 5.0)
	_canvas.draw_line(start, end, Color(TEAL, strength), 3.0)
	_canvas.draw_line(start, end, Color(0.92, 1, 0.98, strength), 1.0)

func hint(at: Vector2, rows: Array) -> void:
	var start := to_screen(at).round()
	if start.x + HINT_WIDTH > size.x:
		start = Vector2(roundf((size.x - HINT_WIDTH) / 2.0) + 16, start.y + 84)
	for i in rows.size():
		var top := start + Vector2(0, i * 30)
		_canvas.draw_texture_rect_region(MOUSE, Rect2(top, Vector2(14, 20)), Rect2(14 if rows[i][0] else 0, 0, 14, 20))
		words(rows[i][1], top + Vector2(22, 16), Color("d9f2ff"))

func words(text: String, at: Vector2, color: Color, centered: bool = false, zoom: int = 2) -> void:
	var left := at
	if centered:
		left.x -= _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x * zoom / 2.0
	_canvas.draw_set_transform(left.round(), 0.0, Vector2(zoom, zoom))
	for offset in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		_canvas.draw_string(_font, offset, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("050817"))
	_canvas.draw_string(_font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)
	_canvas.draw_set_transform(Vector2.ZERO)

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
