extends MovingGame

const FLOOR: float = 318.0
const CEILING: float = 52.0
const MIDDLE: float = (FLOOR + CEILING) / 2.0
const FEET: float = 38.0
const FALL: float = 1900.0
const FASTEST: float = 640.0
const EARLY_PRESS: float = 0.14

var hero_at: Vector2
var side: int = 1
var start_x: float = 0.0
var fall: float = 0.0
var on_plate: bool = true
var turn: float = 0.0
var pace: float = 0.0
var wants_flip: float = 0.0
var holes: Array[Dictionary] = []
var gems: Array[Dictionary] = []
var fires: Array[Dictionary] = []
var built_to: float = 0.0
var last_side: int = 1
var passed: int = 0
var streak: int = 0
var flying_out: float = 0.0
var trail: Array[Dictionary] = []

func setup() -> void:
	hero_at = Vector2(maxf(size.x * 0.26, 206.0), FLOOR - FEET)
	start_x = hero_at.x
	built_to = size.x * 0.75
	last_side = -1
	pace = _top_pace() * 0.8
	_build()

func _top_pace() -> float:
	return (by_level([300.0, 340.0, 380.0, 415.0]) + played * 1.5) * clampf(size.x / 553.0, 0.72, 1.0)

func _build() -> void:
	while built_to < hero_at.x + size.x * 1.5:
		var is_same := randf() < 0.25
		var next_side := last_side if is_same else -last_side
		var time: float = 0.22 if is_same else by_level([0.62, 0.53, 0.46, 0.4]) + randf_range(0.0, 0.22)
		var has_fire: bool = not is_same and built_to > size.x * 2.0 and randf() < by_level([0.12, 0.25, 0.35, 0.45])
		if has_fire:
			time += 0.42
			fires.append({"at": Vector2(built_to + _top_pace() * time * 0.5, MIDDLE), "seed": randf()})
		var from := built_to + _top_pace() * time
		var is_gap := randf() < 0.55
		var length := randf_range(90, 220) if is_gap else 34.0 * randi_range(1, 4)
		holes.append({"side": next_side, "from": from, "to": from + length, "gap": is_gap, "passed": false})
		var y := CEILING + FEET if next_side > 0 else FLOOR - FEET
		for i in int(length / 60.0):
			gems.append({"at": Vector2(from + 30 + i * 60, y), "seed": randf(), "gone": false})
		if not is_same and not has_fire:
			gems.append({"at": Vector2(from - _top_pace() * 0.2, MIDDLE), "seed": randf(), "gone": false})
		built_to = from + length
		last_side = next_side

func on_press() -> void:
	if played > 0.15:
		wants_flip = EARLY_PRESS

func play(delta: float) -> void:
	if Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("move_down"):
		on_press()
	pace = move_toward(pace, _top_pace(), 160.0 * delta)
	wants_flip = maxf(0.0, wants_flip - delta)
	hero_at.x += pace * delta
	if flying_out > 0.0:
		_fly_out(delta)
	else:
		_run(delta)
		_check_fires()
	for shown in gems:
		if flying_out <= 0.0 and shown.at.distance_to(hero_at) < 36.0:
			shown.gone = true
			sparks(shown.at, 10, [LIGHT_TEAL, TEAL, Color.WHITE], 30)
			sound("smash", 1.5 + 0.03 * mini(streak, 20), -11.0)
	gems = gems.filter(func(shown): return not shown.gone and shown.at.x > view_x - 60)
	for hole in holes:
		if not hole.passed and hero_at.x > hole.to + 20:
			hole.passed = true
			if flying_out <= 0.0 and safe_for <= 0.0:
				_pass()
	holes = holes.filter(func(hole): return hole.to > view_x - 60)
	fires = fires.filter(func(shown): return shown.at.x > view_x - 60)
	_build()
	view_x = hero_at.x - lerpf(start_x, size.x * 0.26, minf(1.0, played))
	turn = lerp_angle(turn, 0.0 if side > 0 else PI, minf(1.0, delta * 15.0))
	trail.push_front({"at": hero_at, "turn": turn})
	if trail.size() > 12:
		trail.pop_back()

func _pass() -> void:
	passed += 1
	streak += 1
	if streak % 10 == 0:
		bonus(6, "%d in a row" % streak, hero_at)
	else:
		reward(1, hero_at)

func _run(delta: float) -> void:
	if on_plate and wants_flip > 0.0:
		side = -side
		on_plate = false
		wants_flip = 0.0
		fall = 170.0 * side
		sound("move", 1.3 if side < 0 else 1.0, -3.0)
		sparks(hero_at + Vector2(0, -side * FEET), 10, ICE, 30)
	var plate := FLOOR - FEET if side > 0 else CEILING + FEET
	var hole := _hole_at(hero_at.x)
	if not on_plate or (not hole.is_empty() and hole.gap):
		on_plate = false
		fall = clampf(fall + side * FALL * delta, -FASTEST, FASTEST)
		hero_at.y += fall * delta
		var is_past := (hero_at.y - plate) * side >= 0.0
		if is_past and (hole.is_empty() or not hole.gap) and (hero_at.y - plate) * side < 24.0:
			_touch_down(plate)
		elif (hero_at.y - plate) * side > 70.0:
			_fail()
	if on_plate and not hole.is_empty() and not hole.gap and safe_for <= 0.0:
		_fail()

func _check_fires() -> void:
	if safe_for > 0.0:
		return
	for shown in fires:
		if _fire_place(shown).distance_to(hero_at) < 40.0:
			_fail()
			return

func _fire_place(shown: Dictionary) -> Vector2:
	return shown.at + Vector2(0, sin(clock * 3.0 + shown.seed * 9.0) * 7.0)

func _touch_down(plate: float) -> void:
	hero_at.y = plate
	fall = 0.0
	on_plate = true
	sound("smash", 0.7, -14.0)
	sparks(hero_at + Vector2(0, side * FEET), 8, [EDGE, Color("cbdbfc")], 26)

func _hole_at(x: float) -> Dictionary:
	for hole in holes:
		if hole.side == side and x > hole.from + 4 and x < hole.to - 4:
			return hole
	return {}

func _fail() -> void:
	streak = 0
	mistake(hero_at, 1.3)
	sparks(hero_at, 30, FLAME, 56)
	flying_out = 0.55
	pace = _top_pace() * 0.55
	fall = 0.0

func _fly_out(delta: float) -> void:
	flying_out -= delta
	hero_at.y = lerpf(hero_at.y, MIDDLE, minf(1.0, delta * 9.0))
	if flying_out > 0.0:
		return
	var coming := holes.filter(func(hole): return hole.to > hero_at.x)
	if not coming.is_empty() and coming[0].from < hero_at.x + pace * 0.7:
		side = -coming[0].side
	on_plate = false
	fall = 0.0

func on_good_finish() -> void:
	celebrate(hero_at)

func result_words() -> String:
	return score_words(Issue.count_of(passed, "trap"), "hit")

func result_place() -> Vector2:
	return to_screen(Vector2(hero_at.x, 205)) + Vector2(60, 0)

func paint() -> void:
	_paint_plates(1)
	_paint_plates(-1)
	for shown in gems:
		gem(shown.at, shown.seed)
	for shown in fires:
		fire(_fire_place(shown), PI, shown.seed)
	_paint_hero()
	paint_effects()
	paint_bonus(hero_at)
	if phase == Phase.READY:
		hint(Vector2(minf(hero_at.x + 44, size.x - HINT_WIDTH), hero_at.y - 86), [[true, "Press to flip"]])

func _paint_plates(which: int) -> void:
	var y := FLOOR if which > 0 else CEILING
	var from := view_x - 20.0
	for hole in holes:
		if hole.side != which:
			continue
		if hole.gap:
			_paint_plate(from, hole.from, which, y)
			from = hole.to
			glow(Vector2(hole.from, y + which * 20), 46, RED, 0.3)
			glow(Vector2(hole.to, y + which * 20), 46, RED, 0.3)
	_paint_plate(from, view_x + size.x + 20.0, which, y)
	for hole in holes:
		if hole.side == which and not hole.gap:
			_paint_spikes(hole, which, y)

func _paint_plate(from: float, to: float, which: int, y: float) -> void:
	from = maxf(from, view_x - 20.0)
	to = minf(to, view_x + size.x + 20.0)
	if to <= from:
		return
	var depth := size.y - FLOOR if which > 0 else CEILING
	var place := Rect2(roundf(from - view_x), y if which > 0 else 0.0, roundf(to - from), depth)
	_canvas.draw_rect(place, NAVY)
	_canvas.draw_rect(Rect2(place.position.x, y - (0 if which > 0 else 3), place.size.x, 3), EDGE)
	_canvas.draw_rect(Rect2(place.position.x, y + (3 if which > 0 else -5), place.size.x, 2), Color("0a4ca0"))
	var seam := ceilf(from / 48.0) * 48.0
	while seam < to:
		_canvas.draw_rect(Rect2(roundf(seam - view_x), place.position.y + (6 if which > 0 else 0), 1, depth - 6), Color("173a78"))
		seam += 48.0

func _paint_spikes(hole: Dictionary, which: int, y: float) -> void:
	glow(Vector2((hole.from + hole.to) / 2.0, y - which * 8), 62, RED, 0.4)
	var x: float = hole.from
	while x < hole.to - 8:
		var left := roundf(x - view_x)
		_canvas.draw_colored_polygon(PackedVector2Array([Vector2(left, y), Vector2(left + 17, y), Vector2(left + 8.5, y - which * 21)]), RED)
		_canvas.draw_line(Vector2(left, y), Vector2(left + 8.5, y - which * 21), Color("ff9a8c"), 1.0)
		x += 17.0

func _paint_hero() -> void:
	if celebrating():
		glow(hero_at, 90, TEAL, 0.45)
		hero("up", 4, hero_at)
		return
	if not on_plate and phase == Phase.PLAYING:
		for i in range(trail.size() - 1, 0, -3):
			hero_shadow("mid", 5, trail[i].at, trail[i].turn, side < 0, Color(TEAL, 0.22 - 0.015 * i))
	glow(hero_at, 46, RED if hurt_for > 0.0 else TEAL, 0.35)
	var is_flipped := absf(wrapf(turn, -PI, PI)) > PI / 2.0
	if phase == Phase.READY:
		hero("idle", int(clock * 6.0) % 7, hero_at - Vector2(0, 6))
	elif on_plate:
		var hop := absf(sin(clock * 15.0)) * 5.0 * side
		hero("mid", 5, hero_at - Vector2(0, hop), turn, is_flipped)
		if randf() < 0.35:
			sparks(hero_at + Vector2(-10, side * FEET), 1, [EDGE, Color("cbdbfc")], 14)
	else:
		hero("mid", 5, hero_at, turn, is_flipped)
	if safe_for > 0.0:
		dashed_circle(hero_at, 42)
