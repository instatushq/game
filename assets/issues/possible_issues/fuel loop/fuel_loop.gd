extends MiniGame

const GEMS := [
	preload("res://assets/debris/fuel rocks/textures/fuel gem.png"),
	preload("res://assets/debris/fuel rocks/textures/fuel gem2.png"),
	preload("res://assets/debris/fuel rocks/textures/fuel gem3.png"),
]
const GOLD_GEM := preload("res://assets/issues/possible_issues/fuel loop/gold_gem.png")
const BLACK_HOLE := preload("res://assets/issues/possible_issues/fuel loop/black_hole.gdshader")
const DISC_PACE: float = 0.34
const SWAY: float = 0.03
const SWAY_PACE: float = 0.45
const POWER_BY_COUNT := [0, 1, 2, 3, 4, 6]
## How many crystals the hole eats before it grows.
const MEALS: Array[int] = [5, 10, 16]
const HOLE_SIZES: Array[float] = [0.66, 0.84, 1.02, 1.2]
const HOLE_HEATS: Array[float] = [-0.16, -0.04, 0.08, 0.24]
const HOLE_IN_PICTURE := Vector2(430, 149)
## Keeps gold crystals and burning meteors clear in front of the golden disc.
const DARK_EDGE := Color("3a0f3f")
const COLOR_PACE: float = 1.2
const GOLD_WORTH: int = 3
const GROWTH_POWER: Array[int] = [3, 4, 6]
const FLIGHT_TIME: float = 0.6
const FIRST_FIRE: float = 11.0
const SNAP: float = 30.0
const SNAP_TURN: float = 4.6
const LINE_LENGTH: int = 170
const LINE_STEP: float = 5.0
const TOUCH: float = 16.0
const TURN: float = 12.0
const EDGE_ZONE: float = 60.0
const EDGE_PULL: float = 45.0
const SWEEP_PACE: float = 350.0
const EDGE_CATCH: float = 24.0
const SWEEP_TURN: float = 7.0
const MAX_WHIRLS: int = 3
const WHIRL_LIMIT: float = 120.0
const FULL_WHIRL: int = 5
const FIRE_CURVE: float = 0.22
const TEACHING_TIME: float = 7.0
const DEMO_TIME: float = 3.4
const DEMO_DRAWING: float = 2.4

var hero_at: Vector2
var heading: float = -PI / 2.0
var line: PackedVector2Array = []
var gems: Array[Dictionary] = []
var fires: Array[Dictionary] = []
var rocks: Array[Dictionary] = []
var shapes: Array[Dictionary] = []
var next_gems: float = 1.5
var next_fire: float = FIRST_FIRE
var stage: int = 0
var eaten: int = 0
var flying: Array[Dictionary] = []
var hole_size: float = HOLE_SIZES[0]
var hole_heat: float = HOLE_HEATS[0]
var fed: float = 0.0
var gulp: float = 0.0
var wave: float = INF
var has_looped: bool = false
var whirls: Array[Dictionary] = []
var streaks: Array[Dictionary] = []
var sweep: float = 0.0
var is_swept: bool = false
var is_sheltered: bool = false
var steered_for: float = INF
var start_at: Vector2
var hint_at: Vector2
var hint_radius: float = 84.0
var crystals: int = 0
var disc_turned: float = 0.0

var _sky := Node2D.new()
var _black_hole := ShaderMaterial.new()

func _ready() -> void:
	super()
	good_round = 1.5
	_black_hole.shader = BLACK_HOLE
	_sky.material = _black_hole
	_sky.show_behind_parent = true
	_sky.draw.connect(func() -> void: Place.draw(_sky, size, backdrop))
	_canvas.add_child(_sky)

func setup() -> void:
	issue.draw_signs = _draw_demo_sign
	hint_at = _middle() + Vector2(minf(133.0, size.x * 0.24), -48)
	if size.x < 420:
		hint_at = _middle() + Vector2(0, -56)
		hint_radius = 70.0
	start_at = hint_at + Vector2.from_angle(2.35) * (hint_radius + 6.0) + Vector2(-6, 6)
	hero_at = start_at
	for place in [[30.0, -1.9], [26.0, 0.5], [32.0, 2.6]]:
		_add_gem(hint_at + Vector2.from_angle(place[1]) * place[0])
	_add_gem(_around(232, 3.6))
	_add_gem(_around(236, 0.35))
	rocks = [
		{"at": _around(214, 2.55), "turn": 3.6, "kind": 1},
		{"at": _around(206, -0.75), "turn": -0.7, "kind": 3},
	]
	for i in 100:
		streaks.append({"far": randf(), "angle": randf() * TAU, "length": randf_range(0.03, 0.1), "strength": randf_range(0.12, 0.38), "color": [Color("ff7a4a"), Color("c0246a"), Color("8a2f9a")][i % 3]})

func _middle() -> Vector2:
	return (size / 2.0).floor()

func _around(far: float, angle: float) -> Vector2:
	return _middle() + Vector2.from_angle(angle) * far * Vector2(size.x / 553.0, 1.0)

func _spin() -> float:
	return 1.0 + 0.7 * smoothstep(duration - 12.0, duration - 6.0, played)

func _turning(far: float) -> float:
	return 0.2 * _spin() * sqrt(140.0 / maxf(far, 50.0))

func _current(at: Vector2) -> Vector2:
	var offset := at - _middle()
	var stretch := clampf(size.x / size.y, 0.8, 1.6)
	return Vector2(-offset.y * stretch, offset.x / stretch) * _turning(offset.length())

func _turn_sky(delta: float) -> void:
	var surge := 1.0 + sweep
	disc_turned += DISC_PACE * _spin() * surge * delta
	_black_hole.set_shader_parameter("turned", disc_turned)
	_black_hole.set_shader_parameter("sway", sin(clock * SWAY_PACE) * SWAY)
	gulp = move_toward(gulp, 0.0, delta * 3.0)
	hole_size = lerpf(hole_size, HOLE_SIZES[stage], 1.0 - exp(-4.0 * delta))
	hole_heat = lerpf(hole_heat, HOLE_HEATS[stage], 1.0 - exp(-4.0 * delta))
	fed = move_toward(fed, _share_eaten(), delta * COLOR_PACE)
	_black_hole.set_shader_parameter("fed", fed)
	_black_hole.set_shader_parameter("size", hole_size * (1.0 + 0.07 * gulp))
	_black_hole.set_shader_parameter("warmth", hole_heat + 0.12 * gulp)
	_sky.queue_redraw()
	for streak in streaks:
		streak.angle += _turning(streak.far * size.length() / 2.0) * surge * delta

## A full hole keeps its golden disc for the rest of the game.
func _share_eaten() -> float:
	if stage >= MEALS.size():
		return 1.0
	return minf(1.0, float(eaten) / MEALS[stage])

func idle(delta: float) -> void:
	_turn_sky(delta)
	hero_at.y = start_at.y + roundf(sin(clock * 2.5) * 2.0)

func advance(delta: float) -> void:
	super(delta)
	if phase == Phase.FINISHED:
		_turn_sky(delta)
		_run_whirls(delta)
		_feed(delta)
		_age_shapes(delta)

func play(delta: float) -> void:
	_turn_sky(delta)
	_ride_current(delta)
	_fly(delta)
	_add_more(delta)
	_drift(delta)
	_run_whirls(delta)
	_feed(delta)
	_spread_wave(delta)
	_age_shapes(delta)

func _age_shapes(delta: float) -> void:
	for shape in shapes:
		shape.age += delta
	shapes = shapes.filter(func(shape): return shape.age < 0.55)

func _ride_current(delta: float) -> void:
	hero_at += _current(hero_at) * delta
	for i in line.size():
		line[i] += _current(line[i]) * delta
	for thing in gems + rocks + whirls:
		thing.at += _current(thing.at) * delta

## The mouse rarely touches the very edge, so near it he aims past the pointer and slips out of the frame.
func _aim() -> Vector2:
	var before := (Vector2.ONE * EDGE_ZONE - pointer).max(Vector2.ZERO)
	var after := (pointer - size + Vector2.ONE * EDGE_ZONE).max(Vector2.ZERO)
	return pointer + (after - before) * EDGE_PULL / EDGE_ZONE

func _fly(delta: float) -> void:
	_catch(delta)
	if is_swept:
		_follow_swirl(delta)
	else:
		var wanted := (_aim() - hero_at).angle()
		heading += clampf(angle_difference(heading, wanted) * 14.0, -TURN, TURN) * (1.0 - sweep) * delta
	var pace: float = by_level([238, 252, 266, 280]) + played / duration * 32.0
	pace = lerpf(pace, SWEEP_PACE, sweep)
	hero_at = (hero_at + Vector2.from_angle(heading) * pace * delta).clamp(Vector2(-10, -10), size + Vector2(10, 4))
	if line.is_empty() or line[-1].distance_to(hero_at) > LINE_STEP:
		line.append(hero_at)
		if line.size() > LINE_LENGTH:
			line.remove_at(0)
		_try_closing()

func _catch(delta: float) -> void:
	var offset := (hero_at - _middle()) / (size / 2.0)
	if is_swept and offset.length() < 0.5:
		is_swept = false
		steered_for = 0.0
	elif not is_swept and not Rect2(Vector2.ONE * EDGE_CATCH, size - Vector2.ONE * EDGE_CATCH * 2.0).has_point(hero_at):
		is_swept = true
		is_sheltered = steered_for > 3.0
		sound("move", 0.5, -8.0)
	if not is_swept:
		steered_for += delta
	sweep = move_toward(sweep, 1.0 if is_swept else 0.0, delta / (0.5 if is_swept else 0.35))

## He turns the way the whirlpool spins, even when that is the longer way round, so it carries him instead of bouncing him.
func _follow_swirl(delta: float) -> void:
	var inward := (_middle() - hero_at).normalized()
	var flow := (inward + inward.rotated(-PI / 2.0) * 0.8).angle()
	var difference := wrapf(flow - heading, -PI * 0.6, PI * 1.4)
	heading += clampf(difference * 14.0, -SWEEP_TURN, SWEEP_TURN) * delta

func _try_closing() -> void:
	var last := line.size() - 1
	for i in range(last - 9, 0, -1):
		var touching := i < last - 21 and line[i].distance_to(line[last]) < TOUCH
		if touching or Geometry2D.segment_intersects_segment(line[last - 1], line[last], line[i - 1], line[i]) != null:
			_close_circle(line.slice(i))
			return
	_snap_shut()

## A circle that is almost closed closes by itself.
func _snap_shut() -> void:
	var last := line.size() - 1
	var turned := 0.0
	var before := line[last] - line[last - 1]
	for i in range(last - 2, 0, -2):
		var step := line[i + 1] - line[i]
		turned += step.angle_to(before)
		before = step
		if absf(turned) > SNAP_TURN and line[i].distance_to(line[last]) < SNAP:
			_close_circle(line.slice(i))
			return

func _close_circle(shape: PackedVector2Array) -> void:
	line = PackedVector2Array([hero_at])
	var caught := gems.filter(func(gem): return Geometry2D.is_point_in_polygon(gem.at, shape))
	if caught.is_empty() and whirls.any(func(whirl): return _is_inside(whirl, shape)):
		return
	shapes.append({"points": shape, "age": 0.0, "good": not caught.is_empty()})
	if caught.is_empty():
		sound("empty", 1.0, -10.0)
		return
	has_looped = true
	var whirl := _whirl_in(shape)
	for gem in caught:
		_pull_in(gem, whirl)
	gems = gems.filter(func(gem): return not gem.gone)
	sound("smash", 0.9 + mini(caught.size(), 6) * 0.1, -4.0)

func _whirl_in(shape: PackedVector2Array) -> Dictionary:
	for whirl in whirls:
		if _is_inside(whirl, shape):
			return whirl
	if whirls.size() >= MAX_WHIRLS:
		_pay(whirls[0])
		whirls.remove_at(0)
	var middle := Vector2.ZERO
	for point in shape:
		middle += point / shape.size()
	var radius := 0.0
	for point in shape:
		radius += point.distance_to(middle) / shape.size()
	var whirl := {
		"at": middle,
		"radius": clampf(radius, 40.0, WHIRL_LIMIT),
		"turn": 0.0,
		"strength": 0.0,
		"linger": 0.35,
		"hero_angle": (hero_at - middle).angle(),
		"gems": [],
		"swallowed": 0,
		"closing": false,
	}
	whirls.append(whirl)
	return whirl

func _is_inside(whirl: Dictionary, shape: PackedVector2Array) -> bool:
	return not whirl.closing and Geometry2D.is_point_in_polygon(whirl.at, shape)

func _pull_in(gem: Dictionary, whirl: Dictionary) -> void:
	gem.gone = true
	var offset: Vector2 = gem.at - whirl.at
	whirl.gems.append({"far": offset.length(), "from": maxf(offset.length(), 20.0), "angle": offset.angle(), "turn": gem.turn, "kind": gem.kind, "gold": gem.gold})

func _run_whirls(delta: float) -> void:
	for whirl in whirls:
		whirl.turn += 5.0 * delta
		if whirl.closing:
			whirl.strength -= delta / 0.4
			continue
		whirl.strength = minf(1.0, whirl.strength + delta * 4.0)
		_grow(whirl, delta)
		_swallow(whirl, delta)
		if fires.any(func(moving): return moving.at.distance_to(whirl.at) < whirl.radius * 0.55):
			_break_whirl(whirl)
		elif whirl.gems.is_empty() and _is_done(whirl):
			_pay(whirl)
	gems = gems.filter(func(gem): return not gem.gone)
	whirls = whirls.filter(func(whirl): return not whirl.closing or whirl.strength > 0.0)

func _is_done(whirl: Dictionary) -> bool:
	return whirl.linger <= 0.0 or whirl.swallowed >= FULL_WHIRL or whirl.radius >= WHIRL_LIMIT

func _grow(whirl: Dictionary, delta: float) -> void:
	var offset: Vector2 = hero_at - whirl.at
	var moved := absf(angle_difference(whirl.hero_angle, offset.angle()))
	whirl.hero_angle = offset.angle()
	if offset.length() > whirl.radius * 1.6 + 24.0:
		whirl.linger -= delta
		return
	whirl.linger = 0.35 if moved > 0.4 * delta else whirl.linger - delta
	whirl.radius = minf(WHIRL_LIMIT, whirl.radius + moved * 6.0)
	for gem in gems:
		if not gem.gone and gem.at.distance_to(whirl.at) < whirl.radius * 0.9:
			_pull_in(gem, whirl)

func _swallow(whirl: Dictionary, delta: float) -> void:
	for gem in whirl.gems:
		gem.angle += (2.4 + 40.0 / (gem.far + 12.0)) * delta
		gem.turn += 3.0 * delta
		gem.far -= 66.0 * delta
		if gem.far < 6.0:
			whirl.swallowed += 1
			sparks(whirl.at, 6, [LIGHT_TEAL, Color("25e9b4")], 26)
			flying.append({"from": whirl.at, "kind": gem.kind, "gold": gem.gold, "age": -0.1 * flying.size(), "bend": randf_range(40, 90)})
			sound("move", 1.0 + mini(whirl.swallowed, 6) * 0.12, -8.0)
	whirl.gems = whirl.gems.filter(func(gem): return gem.far >= 6.0)

func _hole_at() -> Vector2:
	return HOLE_IN_PICTURE - Vector2(Place.LEFT + Place.MIDDLE - roundf(size.x / 2.0), 0)

## Caught crystals fly into the black hole, which grows once it has had enough of them.
func _feed(delta: float) -> void:
	for crystal in flying:
		crystal.age += delta
		if crystal.age < FLIGHT_TIME:
			continue
		gulp = 1.0
		sound("move", 0.55 + 0.05 * mini(eaten, 12), -6.0)
		if stage < MEALS.size():
			eaten += GOLD_WORTH if crystal.gold else 1
	flying = flying.filter(func(crystal): return crystal.age < FLIGHT_TIME)
	if stage < MEALS.size() and eaten >= MEALS[stage] and phase == Phase.PLAYING:
		_grow_hole()

func _grow_hole() -> void:
	var power := GROWTH_POWER[stage]
	stage += 1
	eaten = 0
	gulp = 1.0
	wave = 0.0
	shake = maxf(shake, 0.5)
	sound("blast", 0.7, -5.0)
	bonus(power, "The hole is full" if stage == MEALS.size() else "The hole grows", _hole_at() + Vector2(0, 40))
	for i in stage + 1:
		_add_gem(_hole_at() + Vector2.from_angle(randf_range(-0.7, 1.4)) * randf_range(130, 210), Vector2.from_angle(randf() * TAU) * 14.0, true)

## The wave from a growing hole puts out every meteor it passes.
func _spread_wave(delta: float) -> void:
	if wave > size.x * 1.2:
		return
	wave += 620.0 * delta
	for moving in fires:
		if not moving.gone and moving.at.distance_to(_hole_at()) < wave:
			moving.gone = true
			sparks(moving.at, 24, FLAME, 46)

func _pay(whirl: Dictionary) -> void:
	whirl.closing = true
	whirl.gems = []
	if whirl.swallowed == 0:
		return
	crystals += whirl.swallowed
	reward(POWER_BY_COUNT[mini(whirl.swallowed, FULL_WHIRL)], whirl.at)
	ring(whirl.at, 78, Color(LIGHT_TEAL, 0.55), 1.0)
	sparks(whirl.at, 30, [Color("f7f8f8"), LIGHT_TEAL, Color("25e9b4")], 62)
	sound("smash", 1.0 + mini(whirl.swallowed, 6) * 0.1)

func _break_whirl(whirl: Dictionary) -> void:
	for gem in whirl.gems:
		var way := Vector2.from_angle(gem.angle)
		_add_gem(whirl.at + way * maxf(gem.far, 34.0), way * 26.0, gem.gold)
	sparks(whirl.at, 26, [LIGHT_TEAL, Color("ffb547"), Color("ff4d4f")], 46)
	sound("move", 0.6, -6.0)
	_pay(whirl)

func _add_more(delta: float) -> void:
	next_gems -= delta
	next_fire -= delta
	if next_gems <= 0.0 and gems.size() < 11 + stage * 2:
		next_gems = [2.9, 2.5, 2.1, 1.8][stage]
		var middle := Vector2(randf_range(90, size.x - 90), randf_range(90, size.y - 90))
		for tries in 8:
			if middle.distance_to(hero_at) > 90.0:
				break
			middle = Vector2(randf_range(90, size.x - 90), randf_range(90, size.y - 90))
		for i in randi_range(2, 4):
			var is_gold := stage > 0 and i == 0 and randf() < 0.3
			_add_gem(middle + Vector2(randf_range(-46, 46), randf_range(-40, 40)), Vector2.from_angle(randf() * TAU) * randf_range(4, 10), is_gold)
	if next_fire <= 0.0:
		var pace: float = by_level([4.4, 3.4, 2.7, 2.2])
		next_fire = lerpf(pace, pace * 0.6, played / duration)
		_add_fire()

func _add_gem(at: Vector2, speed := Vector2.from_angle(randf() * TAU) * randf_range(4, 10), is_gold: bool = false) -> void:
	for gem in gems:
		if gem.at.distance_to(at) < 26:
			return
	gems.append({"at": at, "speed": speed, "kind": randi() % 3, "turn": randf() * TAU, "gold": is_gold, "gone": false})

func _add_fire() -> void:
	var from_left := randf() < 0.5
	var at := Vector2(-40.0 if from_left else size.x + 40.0, randf_range(30, size.y - 30))
	var goal := hero_at if randf() < 0.45 else Vector2(size.x / 2.0, randf_range(60, size.y - 60))
	var pace: float = by_level([72, 86, 100, 116])
	var curve := FIRE_CURVE * at.distance_to(goal) / pace / 2.0
	fires.append({"at": at, "speed": (goal - at).normalized().rotated(-curve) * pace, "seed": randf(), "gone": false})

func _drift(delta: float) -> void:
	for gem in gems:
		gem.turn += 0.3 * delta
		gem.at = (gem.at + gem.speed * delta).clamp(Vector2(26, 34), size - Vector2(26, 30))
		if gem.at.x < 40 or gem.at.x > size.x - 40:
			gem.speed.x = absf(gem.speed.x) * (1 if gem.at.x < 40 else -1)
		if gem.at.y < 46 or gem.at.y > size.y - 40:
			gem.speed.y = absf(gem.speed.y) * (1 if gem.at.y < 46 else -1)
	for drifting in rocks:
		drifting.turn += delta * 0.2
	for moving in fires:
		moving.speed = moving.speed.rotated(FIRE_CURVE * delta)
		moving.at += moving.speed * delta
		if not Rect2(Vector2(-70, -70), size + Vector2(140, 140)).has_point(moving.at):
			moving.gone = true
		if safe_for <= 0.0 and not (is_swept and is_sheltered) and moving.at.distance_to(hero_at + Vector2(0, 6)) < 27.0:
			_burn(moving)
		elif stage > 0:
			_cut_line(moving.at)
	fires = fires.filter(func(moving): return not moving.gone)

func _burn(by: Dictionary) -> void:
	by.gone = true
	sparks(by.at, 40, FLAME, 54)
	_drop_line(line)
	line = PackedVector2Array([hero_at])
	mistake(hero_at)

func _cut_line(at: Vector2) -> void:
	for i in range(line.size() - 9, 0, -1):
		if line[i].distance_to(at) > 13.0:
			continue
		sparks(line[i], 26, [LIGHT_TEAL, Color("ffb547"), Color.WHITE, Color("ff4d4f")], 46)
		_drop_line(line.slice(0, i + 1))
		line = line.slice(i + 1)
		sound("move", 0.6, -6.0)
		return

func _drop_line(points: PackedVector2Array) -> void:
	if points.size() > 1:
		shapes.append({"points": points, "age": 0.0, "good": false})

func on_finish() -> void:
	fires.clear()
	line = PackedVector2Array()
	for whirl in whirls:
		if not whirl.closing:
			whirl.swallowed += whirl.gems.size()
			_pay(whirl)

func on_good_finish() -> void:
	celebrate(hero_at)

func result_words() -> String:
	return score_words(Issue.count_of(crystals, "crystal"), "hit")

func result_place() -> Vector2:
	return below_hero(hero_at)

func paint_sky() -> void:
	Place.draw_motes(_canvas, size, clock, view_x, mote_color, mote_wind)
	for streak in streaks:
		_paint_streak(streak)

func _paint_streak(streak: Dictionary) -> void:
	var far: float = lerpf(26.0, size.length() / 2.0, streak.far)
	var length: float = (streak.length + 7.0 / far) * (1.0 + (_spin() - 1.0) * 1.2)
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for i in 6:
		points.append(_middle() + Vector2.from_angle(streak.angle + length * i / 5.0) * far)
		colors.append(Color(streak.color, streak.strength * i / 5.0))
	_canvas.draw_polyline_colors(points, colors, 1.0)

func _paint_whirl(whirl: Dictionary) -> void:
	var strength: float = maxf(0.0, whirl.strength)
	for arm in 3:
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for i in 18:
			var inward := lerpf(0.12, 0.74, i / 17.0)
			var far: float = whirl.radius * 0.86 * pow(1.0 - inward, 1.15) + 3.0
			points.append(whirl.at + Vector2.from_angle((arm * TAU + whirl.turn) / 3.0 + inward * 2.6) * far)
			colors.append(Color(LIGHT_TEAL, (0.1 + 0.32 * inward) * strength))
		_canvas.draw_polyline_colors(points, colors, 1.0)
	if whirl.closing:
		glow(whirl.at, 46, TEAL, 0.6 * strength)
	for gem in whirl.gems:
		var zoom := lerpf(0.5, 1.0, clampf(gem.far / gem.from, 0.0, 1.0))
		for back in [2, 1, 0]:
			var at: Vector2 = whirl.at + Vector2.from_angle(gem.angle - back * 0.16) * (gem.far + back * 3.0)
			var tint := Color.WHITE if back == 0 else Color(1, 1, 1, 0.1 * (3 - back))
			sprite(_gem_picture(gem), Rect2(0, 0, 64, 64), at, gem.turn - back * 0.2, tint, zoom)

func _paint_gem_edge(gem: Dictionary) -> void:
	for way in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		sprite(GOLD_GEM, Rect2(0, 0, 64, 64), gem.at + way * 2.0, gem.turn, DARK_EDGE)

func _gem_picture(gem: Dictionary) -> Texture2D:
	return GOLD_GEM if gem.gold else GEMS[gem.kind]

func _paint_flying() -> void:
	for crystal in flying:
		var part := clampf(crystal.age / FLIGHT_TIME, 0.0, 1.0)
		for back in [3, 2, 1, 0]:
			var there := pow(clampf(part - back * 0.05, 0.0, 1.0), 1.6)
			var way: Vector2 = _hole_at() - crystal.from
			var at: Vector2 = crystal.from + way * there + way.orthogonal().normalized() * sin(there * PI) * crystal.bend
			sprite(_gem_picture(crystal), Rect2(0, 0, 64, 64), at, part * 7.0, Color(1, 1, 1, 1.0 if back == 0 else 0.12 * (4 - back)), lerpf(0.75, 0.2, there))

func _paint_wave() -> void:
	if wave > size.x * 1.2:
		return
	var left := clampf(1.0 - wave / size.x, 0.0, 1.0)
	_canvas.draw_arc(_hole_at(), wave, 0, TAU, 72, Color(Color("ffe2a0"), left), 5.0)
	_canvas.draw_arc(_hole_at(), wave * 0.9, 0, TAU, 72, Color(Color("ff8a4f"), left * 0.6), 2.0)

func paint() -> void:
	_paint_wave()
	for whirl in whirls:
		_paint_whirl(whirl)
	for shape in shapes:
		_paint_shape(shape)
	for shown in rocks:
		rock(shown.kind, shown.at, shown.turn)
	for gem in gems:
		glow(gem.at, 46 if gem.gold else 24, Color("ffb547") if gem.gold else Color("25e9b4"), 0.45)
		if gem.gold:
			_paint_gem_edge(gem)
		sprite(_gem_picture(gem), Rect2(0, 0, 64, 64), gem.at, gem.turn)
	_paint_flying()
	for shown in fires:
		glow(shown.at, 46, DARK_EDGE, 0.95)
		fire(shown.at, shown.speed.angle(), shown.seed)
	issue.show_how([[false, "Move to fly"]], MOUSE)
	if _is_teaching():
		_paint_demo()
	_paint_line()
	_paint_hero()
	paint_effects()
	if _is_teaching():
		_paint_hint()

## Shown once the big astronaut of the countdown is out of the way.
func _is_teaching() -> bool:
	if issue.is_hero_flying_in():
		return false
	return phase == Phase.READY or (phase == Phase.PLAYING and not has_looped and played < TEACHING_TIME)

func _paint_hint() -> void:
	var lines := ["Fly in a circle around crystals"]
	if size.x < 420:
		lines = ["Fly in a circle", "around crystals"]
	for i in lines.size():
		words(lines[i], Vector2(size.x / 2.0 + (24 if lines.size() > 1 else 0), size.y - 28 - (lines.size() - 1 - i) * 24), Color("cbdbfc"), true)

func _demo_place(part: float) -> Vector2:
	return hint_at + Vector2.from_angle(2.35 + 6.2 * part) * hint_radius

func _paint_demo() -> void:
	var time := fmod(clock, DEMO_TIME)
	var part := minf(1.0, time / DEMO_DRAWING)
	var points := PackedVector2Array()
	for i in int(part * 90.0) + 2:
		points.append(_demo_place(minf(part, i / 90.0)))
	if part >= 1.0:
		_paint_shape({"points": points, "age": (time - DEMO_DRAWING) * 0.55, "good": true})
	else:
		_paint_rope(points, 0.9)
	var alpha := clampf((DEMO_TIME - time) * 3.0, 0.0, 1.0)
	for i in range(3, -1, -1):
		var ghost := _demo_place(maxf(0.0, part - i * 0.025))
		hero_shadow("halt", 0, ghost, 0.0, false, Color(LIGHT_TEAL, (0.75 if i == 0 else 0.12) * alpha))
	_canvas.draw_texture_rect_region(MOUSE, Rect2((_demo_place(part) + Vector2(38, 8)).round(), Vector2(14, 20)), Rect2(0, 0, 14, 20), Color(1, 1, 1, alpha))

func _draw_demo_sign(signs: Signs) -> void:
	if not _is_teaching():
		return
	var left := roundf(size.x / 2.0) - 26.0
	signs.ink.panel(Vector2(left, 44), Vector2(52, 18), TEAL)
	signs.ink.words_centered("Demo", Vector2(left + 26, 57), LIGHT_TEAL)

func _paint_shape(shape: Dictionary) -> void:
	var fade: float = 1.0 - shape.age / 0.55
	if not shape.good:
		for i in range(0, shape.points.size(), 2):
			_canvas.draw_rect(Rect2((shape.points[i] + Vector2(0, shape.age * 14.0)).round(), Vector2(2, 2)), Color(TEAL, 0.5 * fade))
		return
	if not Geometry2D.triangulate_polygon(shape.points).is_empty():
		_canvas.draw_colored_polygon(shape.points, Color(TEAL, 0.1 * fade))
	var closed: PackedVector2Array = shape.points.duplicate()
	closed.append(shape.points[0])
	_paint_rope(closed, fade)

func _paint_line() -> void:
	if line.size() < 2 or phase != Phase.PLAYING:
		return
	var points := line.duplicate()
	points.append(hero_at)
	_paint_rope(points, 1.0, true)

func _paint_rope(points: PackedVector2Array, strength: float, fade_in: bool = false) -> void:
	for band in [[7.0, Color("007a68"), 0.45], [3.0, TEAL, 1.0], [1.0, Color("f7f8f8"), 1.0]]:
		var colors := PackedColorArray()
		for i in points.size():
			var alpha: float = band[2] * strength
			if fade_in and points.size() > LINE_LENGTH - 30:
				alpha *= minf(1.0, i / 30.0)
			colors.append(Color(band[1], alpha))
		_canvas.draw_polyline_colors(points, colors, band[0])

func _paint_hero() -> void:
	if celebrating():
		glow(hero_at, 90, TEAL, 0.45)
		hero_move("win", hero_at)
		return
	var left := cos(heading) < -0.05
	var tilt := sin(heading) * 0.35
	glow(hero_at, 46, Color("ff4d4f") if hurt_for > 0.0 else TEAL, 0.32)
	if phase == Phase.READY:
		hero("idle", int(clock * 6.0) % 7, hero_at)
	elif hurt_for > 0.0:
		hero_move("hit", hero_at, tilt, left)
	else:
		hero("mid", 5, hero_at, tilt, left)
	if safe_for > 0.0:
		dashed_circle(hero_at + Vector2(3, 7), 46)
