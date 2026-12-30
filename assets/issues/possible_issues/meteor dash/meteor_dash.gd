extends MiniGame

const YELLOW_BARREL := preload("res://assets/issues/possible_issues/barrel invader/barrels/nuke/nuke barrel.png")
const DASHES: float = 3.0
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
const SLOW_MUSIC_PITCH: float = 0.93
const MUFFLED_TRACK: String = "meteor-dash-slow"
const MUFFLED_VOLUME: float = 0.5
const SONG_DIP: float = 0.62

const LONG_DASH: int = 6
const STEEP: float = 0.95
const DASH_LEAN: float = 0.75

@export var rock_power: int = 1

var hero_at: Vector2
var facing_left: bool = false
var heading: float = 0.0
var dashing: bool = false
var dash_to: Vector2
var most_dashes: float = DASHES
var charge: float = DASHES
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
var _muffled := AudioStreamPlayer.new()

@onready var game_track: GameTrack = Music.get_node("GameTrack")

func _ready() -> void:
	super()
	_muffled.bus = &"Music"
	add_child(_muffled)
	game_track.prepare(MUFFLED_TRACK)

func _process(delta: float) -> void:
	super(delta)
	_bend_music(delta)

func _close() -> void:
	super()
	_restore_music()

func _exit_tree() -> void:
	_restore_music()

func setup() -> void:
	hero_at = Vector2(size.x * 0.46, 196)
	if issue.game_manager != null and issue.game_manager.has_part(PartChoice.DASH):
		most_dashes = DASHES + 1.0
	charge = most_dashes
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
	_face(dash_to - hero_at)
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
	music_slow = move_toward(music_slow, _focus() if slowing else 0.0, delta / (0.45 if slowing else 0.4))
	if music_slow == 0.0:
		_restore_music()
		return
	var amount := smoothstep(0.0, 1.0, music_slow)
	_set_music_pitch(lerpf(1.0, SLOW_MUSIC_PITCH, amount))
	_muffle(amount)

## A muffled copy of the song plays under it, since the web build can't run audio effects on samples.
func _muffle(amount: float) -> void:
	if not _muffled.playing:
		_muffled.stream = game_track.find(MUFFLED_TRACK)
		if _muffled.stream == null or not game_track.playing:
			return
		_muffled.play(game_track.get_playback_position())
	_muffled.volume_db = linear_to_db(maxf(amount * MUFFLED_VOLUME, 0.001))
	game_track.dip = lerpf(1.0, SONG_DIP, amount)

func _restore_music() -> void:
	music_slow = 0.0
	_set_music_pitch(1.0)
	_muffled.stop()
	game_track.dip = 1.0

func _set_music_pitch(pitch: float) -> void:
	Music.pitch_scale = pitch
	game_track.pitch_scale = pitch
	_muffled.pitch_scale = pitch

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
	if holding:
		_face(pointer - hero_at)
	charge = minf(most_dashes, charge + delta * CHARGE_SPEED)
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
			charge = minf(most_dashes, charge + ROCK_CHARGE)
			reward(rock_power, rock_hit.at)
			shake = maxf(shake, 0.25)
	for bomb in bombs:
		if not bomb.gone and _near_path(bomb.at, from, hero_at) < 36.0:
			bomb.gone = true
			blasts.append({"at": bomb.at, "wait": 0.07, "done": false})
			charge = minf(most_dashes, charge + 1.0)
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

## Heading is the angle up or down from the side they face: -PI / 2 is straight up.
func _face(way: Vector2) -> void:
	if absf(way.x) > 6.0:
		facing_left = way.x < 0.0
	if way.length() > 6.0:
		heading = atan2(way.y, absf(way.x))

func _dash_pose() -> String:
	if absf(heading) < STEEP:
		return "dash"
	return "dash_up" if heading < 0.0 else "dash_down"

## They lean along the dash. In the two steep poses the body already points up or down.
func _dash_lean() -> float:
	var straight := 0.0 if absf(heading) < STEEP else signf(heading) * PI / 2.0
	return (heading - straight) * DASH_LEAN

func _paint_hero() -> void:
	if celebrating():
		glow(hero_at, 90, TEAL, 0.45)
		hero_move("win", hero_at)
		return
	if dashing:
		var back := (hero_at - dash_to).normalized()
		for i in range(5, 0, -1):
			hero_move_shadow(_dash_pose(), hero_at + back * i * 14.0, _dash_lean(), facing_left, Color(LIGHT_TEAL, 0.35 - 0.05 * i))
	glow(hero_at, 62 if dashing else 46, Color("ff4d4f") if hurt_for > 0.0 else TEAL, 0.35)
	if hurt_for > 0.0:
		hero_move("hit", hero_at, 0.0, facing_left)
	elif dashing or not trail.is_empty() or holding:
		hero_move(_dash_pose(), hero_at, _dash_lean(), facing_left)
	else:
		hero("idle", int(clock * 6.0) % 7, hero_at, 0.0, facing_left)
	_paint_charge(hero_at + Vector2(0, 54))
	if safe_for > 0.2:
		dashed_circle(hero_at + Vector2(3, 7), 46)

func _paint_charge(at: Vector2) -> void:
	for i in int(most_dashes):
		var left := (at + Vector2(i * 10 - most_dashes * 5.0, 0)).round()
		_canvas.draw_rect(Rect2(left, Vector2(8, 5)), Color("070918"))
		_canvas.draw_rect(Rect2(left + Vector2.ONE, Vector2(6, 3)), Color("091e4d"))
		var full := clampf(charge - i, 0.0, 1.0)
		if full > 0.0:
			_canvas.draw_rect(Rect2(left + Vector2.ONE, Vector2(roundf(6.0 * full), 3)), LIGHT_TEAL)
