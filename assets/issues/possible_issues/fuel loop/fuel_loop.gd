extends MiniGame

const GEMS := [
	preload("res://assets/debris/fuel rocks/textures/fuel gem.png"),
	preload("res://assets/debris/fuel rocks/textures/fuel gem2.png"),
	preload("res://assets/debris/fuel rocks/textures/fuel gem3.png"),
]
const POWER_BY_COUNT := [0, 1, 3, 5, 7, 10]
const LINE_LENGTH: int = 150
const LINE_STEP: float = 5.0
const TOUCH: float = 10.0
const TURN: float = 8.0
const EDGE_ZONE: float = 60.0
const EDGE_PULL: float = 45.0
const SWEEP_PACE: float = 290.0
const EDGE_CATCH: float = 24.0
const SWEEP_TURN: float = 7.0
const SKY_SHADER := preload("res://assets/issues/possible_issues/fuel loop/whirlpool_sky.gdshader")
const MAX_WHIRLS: int = 3
const WHIRL_LIMIT: float = 120.0
const FULL_WHIRL: int = 5
const FIRE_CURVE: float = 0.22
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
var next_fire: float = 5.0
var has_looped: bool = false
var whirls: Array[Dictionary] = []
var streaks: Array[Dictionary] = []
var stars: Array[Dictionary] = []
var turn: float = 0.0
var sweep: float = 0.0
var is_swept: bool = false
var is_sheltered: bool = false
var steered_for: float = INF
var start_at: Vector2
var hint_at: Vector2
var hint_radius: float = 84.0
var crystals: int = 0
var _sky := ColorRect.new()
var pointer_was: Vector2 = Vector2.INF

func _ready() -> void:
	super()
	good_round = 1.5
	var material := ShaderMaterial.new()
	material.shader = SKY_SHADER
	material.set_shader_parameter("sky", SKY)
	material.set_shader_parameter("nebula", NEBULA)
	_sky.material = material
	_viewport.add_child(_sky)
	_viewport.move_child(_sky, 0)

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
		streaks.append({"far": randf(), "angle": randf() * TAU, "length": randf_range(0.03, 0.1), "strength": randf_range(0.12, 0.38), "color": [Color("8fb4ff"), Color.WHITE, Color("7fe9e0")][i % 3]})
	for i in 80:
		stars.append({"far": sqrt(randf()), "angle": randf() * TAU, "big": i % 6 == 0})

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
	turn += 0.42 * _spin() * surge * delta
	for streak in streaks:
		streak.angle += _turning(streak.far * size.length() / 2.0) * surge * delta

func idle(delta: float) -> void:
	_turn_sky(delta)
	hero_at.y = start_at.y + roundf(sin(clock * 2.5) * 2.0)
	if clock < 0.8:
		pointer_was = pointer
	elif pointer.distance_to(pointer_was) > 14.0:
		begin()

func advance(delta: float) -> void:
	super(delta)
	if phase == Phase.FINISHED:
		_turn_sky(delta)
		_run_whirls(delta)
		_age_shapes(delta)

func play(delta: float) -> void:
	_turn_sky(delta)
	_ride_current(delta)
	_fly(delta)
	_add_more(delta)
	_drift(delta)
	_run_whirls(delta)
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
	var pace: float = by_level([182, 194, 206, 218]) + played / duration * 24.0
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
	whirl.gems.append({"far": offset.length(), "from": maxf(offset.length(), 20.0), "angle": offset.angle(), "turn": gem.turn, "kind": gem.kind})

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
			sparks(whirl.at, 6, [LIGHT_TEAL, Color("2fffc8")], 26)
			sound("move", 1.0 + mini(whirl.swallowed, 6) * 0.12, -8.0)
	whirl.gems = whirl.gems.filter(func(gem): return gem.far >= 6.0)

func _pay(whirl: Dictionary) -> void:
	whirl.closing = true
	whirl.gems = []
	if whirl.swallowed == 0:
		return
	crystals += whirl.swallowed
	reward(POWER_BY_COUNT[mini(whirl.swallowed, FULL_WHIRL)], whirl.at)
	ring(whirl.at, 78, Color(LIGHT_TEAL, 0.55), 1.0)
	sparks(whirl.at, 30, [Color("eafffb"), LIGHT_TEAL, Color("2fffc8")], 62)
	sound("smash", 1.0 + mini(whirl.swallowed, 6) * 0.1)

func _break_whirl(whirl: Dictionary) -> void:
	for gem in whirl.gems:
		var way := Vector2.from_angle(gem.angle)
		_add_gem(whirl.at + way * maxf(gem.far, 34.0), way * 26.0)
	sparks(whirl.at, 26, [LIGHT_TEAL, Color("ffcf3f"), Color("ff8a3f")], 46)
	sound("move", 0.6, -6.0)
	_pay(whirl)

func _add_more(delta: float) -> void:
	next_gems -= delta
	next_fire -= delta
	if next_gems <= 0.0 and gems.size() < 11:
		next_gems = lerpf(3.4, 2.3, played / duration)
		var middle := Vector2(randf_range(90, size.x - 90), randf_range(90, size.y - 90))
		for tries in 8:
			if middle.distance_to(hero_at) > 90.0:
				break
			middle = Vector2(randf_range(90, size.x - 90), randf_range(90, size.y - 90))
		for i in randi_range(1, 4):
			_add_gem(middle + Vector2(randf_range(-46, 46), randf_range(-40, 40)))
	if next_fire <= 0.0:
		var pace: float = by_level([3.6, 2.8, 2.1, 1.8])
		next_fire = lerpf(pace, pace * 0.6, played / duration)
		_add_fire()

func _add_gem(at: Vector2, speed := Vector2.from_angle(randf() * TAU) * randf_range(4, 10)) -> void:
	for gem in gems:
		if gem.at.distance_to(at) < 26:
			return
	gems.append({"at": at, "speed": speed, "kind": randi() % 3, "turn": randf() * TAU, "gone": false})

func _add_fire() -> void:
	var from_left := randf() < 0.5
	var at := Vector2(-40.0 if from_left else size.x + 40.0, randf_range(30, size.y - 30))
	var goal := hero_at if randf() < 0.45 else Vector2(size.x / 2.0, randf_range(60, size.y - 60))
	var pace: float = by_level([78, 94, 110, 128])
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
		if safe_for <= 0.0 and not (is_swept and is_sheltered) and moving.at.distance_to(hero_at + Vector2(0, 6)) < 32.0:
			_burn(moving)
		else:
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
		sparks(line[i], 26, [LIGHT_TEAL, Color("ffcf3f"), Color.WHITE, Color("ff8a3f")], 46)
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
	var places := PackedVector4Array()
	var turns := PackedFloat32Array()
	for i in MAX_WHIRLS:
		var shown := i < whirls.size()
		places.append(Vector4(whirls[i].at.x, whirls[i].at.y, whirls[i].radius, maxf(0.0, whirls[i].strength)) if shown else Vector4.ZERO)
		turns.append(whirls[i].turn if shown else 0.0)
	_sky.size = size
	_sky.material.set_shader_parameter("size", size)
	_sky.material.set_shader_parameter("turn", turn)
	_sky.material.set_shader_parameter("whirls", places)
	_sky.material.set_shader_parameter("whirl_turns", turns)
	for star in stars:
		var at: Vector2 = (_middle() + Vector2.from_angle(star.angle + turn * 0.35) * star.far * size.length() / 2.0).floor()
		_canvas.draw_rect(Rect2(at, Vector2.ONE), Color(0.6, 0.8, 1, 0.45))
		if star.big:
			_canvas.draw_rect(Rect2(at - Vector2(2, 0), Vector2(5, 1)), Color(0.3, 0.7, 0.8, 0.3))
			_canvas.draw_rect(Rect2(at - Vector2(0, 2), Vector2(1, 5)), Color(0.3, 0.7, 0.8, 0.3))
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
			var tint := Color(1.12, 1.12, 1.12) if back == 0 else Color(1, 1, 1, 0.1 * (3 - back))
			sprite(GEMS[gem.kind], Rect2(0, 0, 64, 64), at, gem.turn - back * 0.2, tint, zoom)

func paint() -> void:
	for whirl in whirls:
		_paint_whirl(whirl)
	for shape in shapes:
		_paint_shape(shape)
	for shown in rocks:
		rock(shown.kind, shown.at, shown.turn)
	for gem in gems:
		glow(gem.at, 24, Color("2fffc8"), 0.45)
		sprite(GEMS[gem.kind], Rect2(0, 0, 64, 64), gem.at, gem.turn)
	for shown in fires:
		fire(shown.at, shown.speed.angle(), shown.seed)
	if phase == Phase.READY:
		_paint_demo()
	_paint_line()
	_paint_hero()
	paint_effects()
	if phase == Phase.READY or (phase == Phase.PLAYING and not has_looped and played < 7.0):
		_paint_hint()

func _paint_hint() -> void:
	var lines := ["Fly in a circle around crystals"]
	if size.x < 420:
		lines = ["Fly in a circle", "around crystals"]
	for i in lines.size():
		words(lines[i], Vector2(size.x / 2.0 + (24 if lines.size() > 1 else 0), size.y - 28 - (lines.size() - 1 - i) * 24), Color("d9f2ff"), true)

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
	if phase != Phase.READY:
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
	for band in [[7.0, Color("1a8f94"), 0.45], [3.0, TEAL, 1.0], [1.0, Color("eafffb"), 1.0]]:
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
		hero("up", 4, hero_at)
		return
	var left := cos(heading) < -0.05
	var tilt := sin(heading) * 0.35 * (-1.0 if left else 1.0)
	glow(hero_at, 46, Color("ff3b4e") if hurt_for > 0.0 else TEAL, 0.32)
	if phase == Phase.READY:
		hero("idle", int(clock * 6.0) % 7, hero_at)
	elif hurt_for > 0.0:
		hero("halt", 2, hero_at, tilt, left)
	else:
		hero("mid", 5, hero_at, tilt, left)
	if safe_for > 0.0:
		dashed_circle(hero_at + Vector2(3, 7), 46)
