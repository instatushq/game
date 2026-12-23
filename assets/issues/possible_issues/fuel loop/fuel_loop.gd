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
const HINT_CIRCLE := [Vector2(0, 0), Vector2(-14, -36), Vector2(-12, -76), Vector2(8, -122), Vector2(58, -158), Vector2(126, -156), Vector2(170, -116), Vector2(174, -66), Vector2(148, -20), Vector2(98, 0), Vector2(46, 4)]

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
var pointer_was: Vector2 = Vector2.INF

func setup() -> void:
	hero_at = Vector2(size.x * 0.34, 282)
	for offset in [Vector2(76, -94), Vector2(112, -106), Vector2(96, -66)]:
		_add_gem(hero_at + offset)
	_add_gem(Vector2(size.x * 0.16, 90))
	_add_gem(Vector2(size.x * 0.84, 112))
	rocks = [
		{"at": Vector2(size.x * 0.72, 70), "turn": 0.4, "kind": 3},
		{"at": Vector2(size.x * 0.2, 250), "turn": 1.4, "kind": 1},
	]

func idle(_delta: float) -> void:
	hero_at.y = 282 + roundf(sin(clock * 2.5) * 2.0)
	if clock < 0.8:
		pointer_was = pointer
	elif pointer.distance_to(pointer_was) > 14.0:
		begin()

func play(delta: float) -> void:
	_fly(delta)
	_add_more(delta)
	_drift(delta)
	for shape in shapes:
		shape.age += delta
	shapes = shapes.filter(func(shape): return shape.age < 0.55)

func _fly(delta: float) -> void:
	var wanted := (pointer - hero_at).angle()
	heading += clampf(angle_difference(heading, wanted) * 14.0, -TURN, TURN) * delta
	var pace: float = by_level([182, 194, 206, 218]) + played / duration * 24.0
	hero_at += Vector2.from_angle(heading) * pace * delta
	var low := Vector2(26, 34)
	var high := size - Vector2(26, 30)
	if hero_at.x < low.x or hero_at.x > high.x:
		heading = PI - heading
	if hero_at.y < low.y or hero_at.y > high.y:
		heading = -heading
	hero_at = hero_at.clamp(low, high)
	if line.is_empty() or line[-1].distance_to(hero_at) > LINE_STEP:
		line.append(hero_at)
		if line.size() > LINE_LENGTH:
			line.remove_at(0)
		_try_closing()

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
	shapes.append({"points": shape, "age": 0.0, "good": not caught.is_empty()})
	if caught.is_empty():
		sound("empty", 1.0, -10.0)
		return
	has_looped = true
	var middle := Vector2.ZERO
	for gem in caught:
		gem.gone = true
		middle += gem.at / caught.size()
		sparks(gem.at, 14, [Color("eafffb"), LIGHT_TEAL, Color("2fffc8")], 46)
		ring(gem.at, 24, LIGHT_TEAL)
	gems = gems.filter(func(gem): return not gem.gone)
	reward(POWER_BY_COUNT[mini(caught.size(), 5)], middle)
	sound("smash", 0.9 + mini(caught.size(), 6) * 0.1)
	shake = minf(0.15 * caught.size(), 0.6)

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
		var pace: float = by_level([3.6, 2.8, 2.1, 1.6])
		next_fire = lerpf(pace, pace * 0.6, played / duration)
		_add_fire()

func _add_gem(at: Vector2) -> void:
	for gem in gems:
		if gem.at.distance_to(at) < 26:
			return
	gems.append({"at": at, "speed": Vector2.from_angle(randf() * TAU) * randf_range(6, 16), "kind": randi() % 3, "age": 0.0, "gone": false})

func _add_fire() -> void:
	var from_left := randf() < 0.5
	var at := Vector2(-40.0 if from_left else size.x + 40.0, randf_range(30, size.y - 30))
	var goal := hero_at if randf() < 0.45 else Vector2(size.x / 2.0, randf_range(60, size.y - 60))
	var pace: float = by_level([78, 94, 110, 128])
	fires.append({"at": at, "speed": (goal - at).normalized() * pace, "seed": randf(), "gone": false})

func _drift(delta: float) -> void:
	for gem in gems:
		gem.age += delta
		gem.at += gem.speed * delta
		if gem.at.x < 40 or gem.at.x > size.x - 40:
			gem.speed.x = absf(gem.speed.x) * (1 if gem.at.x < 40 else -1)
		if gem.at.y < 46 or gem.at.y > size.y - 40:
			gem.speed.y = absf(gem.speed.y) * (1 if gem.at.y < 46 else -1)
	for drifting in rocks:
		drifting.turn += delta * 0.2
	for moving in fires:
		moving.at += moving.speed * delta
		if not Rect2(Vector2(-70, -70), size + Vector2(140, 140)).has_point(moving.at):
			moving.gone = true
		if safe_for <= 0.0 and moving.at.distance_to(hero_at + Vector2(0, 6)) < 32.0:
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
	celebrate(hero_at)

func paint() -> void:
	for shape in shapes:
		_paint_shape(shape)
	for shown in rocks:
		rock(shown.kind, shown.at, shown.turn)
	for gem in gems:
		glow(gem.at, 24, Color("2fffc8"), 0.45)
		sprite(GEMS[gem.kind], Rect2(0, 0, 64, 64), gem.at + Vector2(0, roundf(sin(clock * 3.0 + gem.kind) * 2.0)))
	for shown in fires:
		fire(shown.at, shown.speed.angle(), shown.seed)
	if phase == Phase.READY:
		_paint_hint_circle()
	_paint_line()
	_paint_hero()
	paint_effects()
	if phase == Phase.READY or (phase == Phase.PLAYING and not has_looped and played < 7.0):
		_paint_hint()

func _paint_hint() -> void:
	var lines := ["Fly a circle around the crystals"]
	if size.x < 420:
		lines = ["Fly a circle", "around the crystals"]
	for i in lines.size():
		words(lines[i], Vector2(size.x / 2.0 + (24 if lines.size() > 1 else 0), size.y - 28 - (lines.size() - 1 - i) * 24), Color("d9f2ff"), true)

func _paint_hint_circle() -> void:
	for i in HINT_CIRCLE.size() - 1:
		for step in 5:
			var at: Vector2 = Vector2(size.x * 0.34, 282) + HINT_CIRCLE[i].lerp(HINT_CIRCLE[i + 1], step / 5.0)
			_canvas.draw_rect(Rect2(at.round(), Vector2(2, 2)), Color(LIGHT_TEAL, 0.55))

func _paint_shape(shape: Dictionary) -> void:
	var fade: float = 1.0 - shape.age / 0.55
	if not shape.good:
		for i in range(0, shape.points.size(), 2):
			_canvas.draw_rect(Rect2((shape.points[i] + Vector2(0, shape.age * 14.0)).round(), Vector2(2, 2)), Color(TEAL, 0.5 * fade))
		return
	if not Geometry2D.triangulate_polygon(shape.points).is_empty():
		_canvas.draw_colored_polygon(shape.points, Color(TEAL, 0.4 * fade))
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
	if phase == Phase.FINISHED:
		glow(hero_at, 90, TEAL, 0.45)
		hero("up", 4, hero_at)
		finished_message(hero_at)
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
