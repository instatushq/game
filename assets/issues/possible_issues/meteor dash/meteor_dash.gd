extends MiniGame

const YELLOW_BARREL := preload("res://assets/issues/possible_issues/barrel invader/barrels/nuke/nuke barrel.png")
const DASH_SPEED: float = 1300.0
const DASH_MIN: float = 60.0
const DASH_MAX: float = 250.0
const SLOW: float = 0.2
const LONG_AIM_SPEED: float = 0.65
const LONG_AIM := Vector2(0.6, 1.8)
const CHARGE_SPEED: float = 0.45
const ROCK_CHARGE: float = 0.34
const BLAST: float = 90.0
const LANE: float = 19.0
const SLOW_MUSIC := preload("res://assets/audio/background/music_slow.ogg")
const SLOW_TRACK: String = "meteor-dash-slow"
const SLOW_MUSIC_PITCH: float = 0.93
const QUIET_MUSIC: float = 0.35

const LONG_DASH: int = 6

@export var rock_power: int = 1

var hero_at: Vector2
var facing_left: bool = false
var dashing: bool = false
var dash_to: Vector2
var charge: float = 3.0
var rocks: Array[Dictionary] = []
var fires: Array[Dictionary] = []
var bombs: Array[Dictionary] = []
var blasts: Array[Dictionary] = []
var trail: Array[Dictionary] = []
var next_rock: float = 0.0
var next_fire: float = 3.0
var next_bomb: float = 6.0
var run: int = 0
var smashed: int = 0
var aimed_for: float = 0.0
var music_slow: float = 0.0
var _slow_music := AudioStreamPlayer.new()
var _song: AudioStreamPlayer = Music

@onready var game_track: GameTrack = Music.get_node("GameTrack")

func _ready() -> void:
	super()
	_slow_music.bus = &"Music"
	add_child(_slow_music)
	game_track.prepare(SLOW_TRACK)

func _process(delta: float) -> void:
	super(delta)
	_bend_music(delta)

func _close() -> void:
	super()
	_restore_music()

func _exit_tree() -> void:
	_restore_music()

func setup() -> void:
	AudioServer.register_stream_as_sample(SLOW_MUSIC)
	hero_at = Vector2(size.x * 0.46, 196)
	charge = 3.0
	for i in 10:
		var angle := 0.55 + i / 9.0 * (TAU - 1.1) + randf_range(-0.12, 0.12)
		var at := hero_at + Vector2(cos(angle) * randf_range(150, 210), sin(angle) * randf_range(105, 150))
		_add_rock(_inside(at, 34.0))

func idle(delta: float) -> void:
	hero_at.y = 196 + roundf(sin(clock * 2.5) * 3.0)
	_move_rocks(delta * 0.5)

func on_press() -> void:
	dashing = false

func on_release() -> void:
	if charge < 1.0:
		sound("empty", 1.0, -8.0)
		return
	charge -= 1.0
	aimed_for = 0.0
	dash_to = _dash_end()
	facing_left = dash_to.x < hero_at.x
	dashing = true
	run = 0
	trail.append({"from": hero_at, "to": hero_at, "age": 0.0})
	sound("launch", 1.2, -4.0)

## Slow motion wears off when aiming takes long.
func _focus() -> float:
	return 1.0 - smoothstep(LONG_AIM.x, LONG_AIM.y, aimed_for)

func _bend_music(delta: float) -> void:
	var slowing := holding and phase == Phase.PLAYING
	if not slowing and music_slow == 0.0:
		return
	if music_slow == 0.0 or _is_song_replaced():
		_pick_song()
	music_slow = move_toward(music_slow, _focus() if slowing else 0.0, delta / (0.45 if slowing else 0.4))
	if music_slow == 0.0:
		_restore_music()
		return
	if _song.playing and _slow_music.stream != null and not _slow_music.playing:
		_slow_music.play(_song.get_playback_position())
	var amount := smoothstep(0.0, 1.0, music_slow)
	var wobble := sin(clock * TAU * 1.7) * 0.005 * amount
	_song.pitch_scale = lerpf(1.0, SLOW_MUSIC_PITCH, amount) + wobble
	if _slow_music.playing:
		game_track.dip = lerpf(1.0, QUIET_MUSIC, amount)
	_slow_music.pitch_scale = _song.pitch_scale
	_slow_music.volume_db = linear_to_db(maxf(amount * game_track.loudness_of(_song), 0.001))

func _pick_song() -> void:
	_song.pitch_scale = 1.0
	_slow_music.stop()
	var has_own_song := game_track.playing
	_song = game_track if has_own_song else Music
	_slow_music.stream = game_track.find(SLOW_TRACK) if has_own_song else SLOW_MUSIC

func _is_song_replaced() -> bool:
	return _song == Music and game_track.playing

func _restore_music() -> void:
	music_slow = 0.0
	_slow_music.stop()
	_song.pitch_scale = 1.0
	game_track.dip = 1.0

func _dash_end() -> Vector2:
	var way := pointer - hero_at
	if way.length() < 1.0:
		way = Vector2.RIGHT
	var to := hero_at + way.normalized() * clampf(way.length(), DASH_MIN, DASH_MAX)
	return to.clamp(Vector2(34, 44), size - Vector2(34, 66))

func _inside(at: Vector2, edge: float) -> Vector2:
	return at.clamp(Vector2(edge, edge + 14), size - Vector2(edge, edge + 14))

func play(real_delta: float) -> void:
	var delta := real_delta
	if holding:
		aimed_for += real_delta
		delta *= lerpf(LONG_AIM_SPEED, SLOW, _focus())
	else:
		aimed_for = maxf(0.0, aimed_for - real_delta)
	if holding and absf(pointer.x - hero_at.x) > 6.0:
		facing_left = pointer.x < hero_at.x
	charge = minf(3.0, charge + delta * CHARGE_SPEED)
	for streak in trail:
		streak.age += real_delta
	trail = trail.filter(func(streak): return streak.age < 0.35)
	if dashing:
		_dash(delta)
	_add_more(delta)
	_move_rocks(delta)
	_move_fires(delta)
	_run_blasts(delta)

func _dash(delta: float) -> void:
	var from := hero_at
	hero_at = hero_at.move_toward(dash_to, DASH_SPEED * delta)
	trail[-1].to = hero_at
	trail[-1].age = 0.0
	for rock_hit in rocks:
		if not rock_hit.gone and _near_path(rock_hit.at, from, hero_at) < 34.0:
			_break(rock_hit)
			charge = minf(3.0, charge + ROCK_CHARGE)
			reward(rock_power, rock_hit.at)
			shake = maxf(shake, 0.25)
	for bomb in bombs:
		if not bomb.gone and _near_path(bomb.at, from, hero_at) < 36.0:
			bomb.gone = true
			blasts.append({"at": bomb.at, "wait": 0.07, "done": false})
			charge = minf(3.0, charge + 1.0)
	for fire_hit in fires:
		if _near_path(fire_hit.at, from, hero_at) < 26.0:
			fire_hit.gone = true
			sparks(fire_hit.at, 14, FLAME, 40)
	_clear_gone()
	if hero_at.is_equal_approx(dash_to):
		dashing = false
		safe_for = maxf(safe_for, 0.16)

func _near_path(at: Vector2, from: Vector2, to: Vector2) -> float:
	return at.distance_to(Geometry2D.get_closest_point_to_segment(at, from, to))

func _break(target: Dictionary) -> void:
	target.gone = true
	run += 1
	smashed += 1
	if run == LONG_DASH:
		bonus(LONG_DASH, "%d in one dash" % LONG_DASH, hero_at)
	rock_pieces(target.at)
	sound("smash", 0.9 + minf(run, 8) * 0.08, -3.0)

func _run_blasts(delta: float) -> void:
	for blast in blasts:
		blast.wait -= delta
		if blast.wait > 0:
			continue
		blast.done = true
		explosion(blast.at, NUKE_EXPLOSION, 2.0)
		ring(blast.at, BLAST, Color("ffe2a0"), 3.0)
		sparks(blast.at, 60, [Color("ffe2a0"), Color("ff4d4f"), Color.WHITE], 90)
		sound("blast", 1.0, -4.0)
		shake = 0.8
		var broken := 0
		for target in rocks:
			if not target.gone and target.at.distance_to(blast.at) < BLAST + 14.0:
				_break(target)
				broken += 1
		for target in fires:
			if target.at.distance_to(blast.at) < BLAST:
				target.gone = true
		for target in bombs:
			if not target.gone and target.at.distance_to(blast.at) < BLAST:
				target.gone = true
				blasts.append({"at": target.at, "wait": 0.12, "done": false})
		if broken > 0:
			reward(broken * rock_power, blast.at)
	blasts = blasts.filter(func(blast): return not blast.done)
	_clear_gone()

func _clear_gone() -> void:
	var remains := func(thing: Dictionary) -> bool: return not thing.gone
	rocks = rocks.filter(remains)
	fires = fires.filter(remains)
	bombs = bombs.filter(remains)

func _add_more(delta: float) -> void:
	next_rock -= delta
	next_fire -= delta
	next_bomb -= delta
	if next_rock <= 0.0 and rocks.size() < 16:
		next_rock = lerpf(0.75, 0.45, played / duration)
		var at := _outside()
		for i in randi_range(2, 3):
			_add_rock(at + Vector2(randf_range(-44, 44), randf_range(-44, 44)))
	if next_fire <= 0.0:
		var pace: float = by_level([1.1, 1.05, 0.95, 1.5])
		next_fire = lerpf(pace, pace * 0.6, played / duration)
		var most: int = by_level([2, 2, 2, 3])
		_add_fires(most if played > duration * 0.4 else most - 1)
	if next_bomb <= 0.0 and bombs.size() < 2:
		next_bomb = randf_range(6.0, 9.0)
		bombs.append({"at": _outside(), "to": _inside(Vector2(randf() * size.x, randf() * size.y), 70.0), "gone": false})

func _outside() -> Vector2:
	if randf() * (size.x + size.y) < size.x:
		return Vector2(randf() * size.x, -34.0 if randf() < 0.5 else size.y + 34.0)
	return Vector2(-34.0 if randf() < 0.5 else size.x + 34.0, randf() * size.y)

func _add_rock(at: Vector2) -> void:
	var goal := size * Vector2(randf_range(0.25, 0.75), randf_range(0.25, 0.75))
	rocks.append({
		"at": at,
		"speed": (goal - at).normalized() * randf_range(32, 62),
		"turn": randf() * TAU,
		"spin": randf_range(-1.2, 1.2),
		"kind": randi() % 4,
		"gone": false,
	})

func _add_fires(count: int) -> void:
	var from := _outside()
	var way := (hero_at + Vector2(randf_range(-40, 40), randf_range(-40, 40)) - from).normalized()
	var pace: float = by_level([150, 165, 185, 210]) * randf_range(0.85, 1.15)
	for i in count:
		var place := i - (count - 1) / 2.0
		var at := from + way.orthogonal() * place * 46.0 - way * absf(place) * 34.0
		fires.append({"at": at, "speed": way * pace, "seed": randf(), "gone": false})

func _move_rocks(delta: float) -> void:
	for moving in rocks:
		moving.at += moving.speed * delta
		moving.turn += moving.spin * delta
		if (moving.at.x < 24 and moving.speed.x < 0) or (moving.at.x > size.x - 24 and moving.speed.x > 0):
			moving.speed.x *= -1
		if (moving.at.y < 24 and moving.speed.y < 0) or (moving.at.y > size.y - 24 and moving.speed.y > 0):
			moving.speed.y *= -1
	for bomb in bombs:
		bomb.at = bomb.at.move_toward(bomb.to, 46.0 * delta)

func _move_fires(delta: float) -> void:
	var was_hit := false
	for moving in fires:
		moving.at += moving.speed * delta
		if not Rect2(Vector2(-60, -60), size + Vector2(120, 120)).has_point(moving.at):
			moving.gone = true
		if not dashing and safe_for <= 0.0 and moving.at.distance_to(hero_at + Vector2(0, 6)) < 34.0:
			was_hit = true
			sparks(moving.at, 40, FLAME, 54)
	if was_hit:
		mistake(hero_at, 1.1)
		for moving in fires:
			if moving.at.distance_to(hero_at) < 124.0:
				moving.gone = true
				sparks(moving.at, 8, FLAME, 30)
	_clear_gone()

func on_finish() -> void:
	dashing = false
	fires.clear()

func on_good_finish() -> void:
	celebrate(hero_at)

func result_words() -> String:
	return score_words(Issue.count_of(smashed, "rock"), "hit")

func result_place() -> Vector2:
	return below_hero(hero_at)

func paint() -> void:
	if holding and phase == Phase.PLAYING:
		_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.157, 0.55, 0.16 * _focus()))
		_paint_lane()
	for streak in trail:
		_paint_streak(streak)
	for shown in rocks:
		rock(shown.kind, shown.at, shown.turn)
	for bomb in bombs:
		glow(bomb.at, 46, Color("ffb547"), 0.36 + sin(clock * 8.0) * 0.1)
		sprite(YELLOW_BARREL, Rect2(0, 0, 34, 40), bomb.at)
	for shown in fires:
		fire(shown.at, shown.speed.angle(), shown.seed)
	if holding and phase == Phase.PLAYING:
		corners(_dash_end(), Vector2(20, 20), LIGHT_TEAL if charge >= 1.0 else Color("ff4d4f"))
	paint_bonus(hero_at)
	_paint_hero()
	paint_effects()
	if phase == Phase.READY:
		hint(hero_at + Vector2(64, -10), [[true, "Hold to aim"], [false, "Let go to dash"]])

func _paint_lane() -> void:
	var to := _dash_end()
	var ready := charge >= 1.0
	var color := LIGHT_TEAL if ready else Color("ff4d4f")
	var fill := Color("25e9b4") if ready else Color("ff4d4f")
	var side := (to - hero_at).normalized().orthogonal() * LANE
	_canvas.draw_polygon([hero_at + side, to + side, to - side, hero_at - side], [Color(fill, 0.42), Color(fill, 0.1), Color(fill, 0.1), Color(fill, 0.42)])
	_canvas.draw_line(hero_at + side, to + side, color, 2.0)
	_canvas.draw_line(hero_at - side, to - side, color, 2.0)
	for mark in [0.3, 0.52, 0.74]:
		var middle := hero_at.lerp(to, mark)
		_canvas.draw_line(middle + side, middle - side, Color(color, 0.6), 1.0)

func _paint_streak(streak: Dictionary) -> void:
	var fade: float = 1.0 - streak.age / 0.35
	for band in [[34.0, Color("007a68"), 0.2], [22.0, TEAL, 0.32], [10.0, LIGHT_TEAL, 0.6], [3.0, Color.WHITE, 1.0]]:
		var side: Vector2 = (streak.to - streak.from).normalized().orthogonal() * band[0] / 2.0
		if side == Vector2.ZERO:
			continue
		var clear := Color(band[1], 0.0)
		var full := Color(band[1], band[2] * fade)
		_canvas.draw_polygon([streak.from + side, streak.to + side, streak.to - side, streak.from - side], [clear, full, full, clear])

func _paint_hero() -> void:
	if celebrating():
		glow(hero_at, 90, TEAL, 0.45)
		hero("up", 4, hero_at)
		return
	var pose := "idle"
	var frame := int(clock * 6.0) % 7
	var tilt := 0.0
	if hurt_for > 0.0:
		pose = "halt"
		frame = 2
	elif dashing or not trail.is_empty() or holding:
		pose = "mid"
		frame = 5
		tilt = -0.15 if facing_left else 0.15
	if dashing:
		var back := (hero_at - dash_to).normalized()
		for i in range(5, 0, -1):
			hero_shadow(pose, frame, hero_at + back * i * 14.0, tilt, facing_left, Color(LIGHT_TEAL, 0.35 - 0.05 * i))
	glow(hero_at, 62 if dashing else 46, Color("ff4d4f") if hurt_for > 0.0 else TEAL, 0.35)
	hero(pose, frame, hero_at, tilt, facing_left)
	_paint_charge(hero_at + Vector2(0, 54))
	if safe_for > 0.2:
		dashed_circle(hero_at + Vector2(3, 7), 46)

func _paint_charge(at: Vector2) -> void:
	for i in 3:
		var left := (at + Vector2(-15 + i * 10, 0)).round()
		_canvas.draw_rect(Rect2(left, Vector2(8, 5)), Color("070918"))
		_canvas.draw_rect(Rect2(left + Vector2.ONE, Vector2(6, 3)), Color("091e4d"))
		var full := clampf(charge - i, 0.0, 1.0)
		if full > 0.0:
			_canvas.draw_rect(Rect2(left + Vector2.ONE, Vector2(roundf(6.0 * full), 3)), LIGHT_TEAL)
