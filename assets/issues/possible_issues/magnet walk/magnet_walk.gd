extends MovingGame

const PLATE_DARK := Color("120a3c")
const PLATE := Color("22146a")
const PLATE_LIGHT := Color("3c2894")
const PLATE_GLOW := Color("8a54d8")
const PLATE_EDGE := Color("ffb8dc")

enum Part {STEADY, ZIGZAG, ROLLERS, SWINGING, PADS, LOOSE, RUSH}
enum Trap {GAP, SPIKES, LOOSE}

const FLOOR: float = 318.0
const CEILING: float = 52.0
const MIDDLE: float = (FLOOR + CEILING) / 2.0
const FEET: float = 38.0
const FALL: float = 1900.0
const FASTEST: float = 640.0
const EARLY_PRESS: float = 0.14
const FLIP_TIME: float = 0.36
const RUSH: float = 1.35
const ROLLER: float = 18.0
const SWING: float = 100.0
const FIRST_PARTS := [Part.ZIGZAG, Part.ROLLERS, Part.SWINGING, Part.PADS]
const LATER_PARTS := [Part.STEADY, Part.LOOSE, Part.RUSH]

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
var rollers: Array[Dictionary] = []
var pads: Array[Dictionary] = []
var rushes: Array[Dictionary] = []
var parts: Array = []
var last_part: Part = Part.STEADY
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
	return (by_level([335.0, 385.0, 430.0, 470.0]) + played * 1.5) * clampf(size.x / 553.0, 0.72, 1.0)

func _is_rushing() -> bool:
	return rushes.any(func(rush): return hero_at.x > rush.from and hero_at.x < rush.to)

func _build() -> void:
	while built_to < hero_at.x + size.x * 1.5:
		match _next_part():
			Part.STEADY: _build_steady(by_level([3, 4, 4, 5]), 1.0)
			Part.ZIGZAG: _build_zigzag()
			Part.ROLLERS: _build_rollers()
			Part.SWINGING: _build_swinging()
			Part.PADS: _build_pads()
			Part.LOOSE: _build_loose()
			Part.RUSH: _build_rush()
		built_to += _top_pace() * 0.16

func _next_part() -> Part:
	if built_to < size.x:
		return Part.STEADY
	if parts.is_empty():
		parts = FIRST_PARTS + (LATER_PARTS if level > 0 else [Part.STEADY])
		parts.shuffle()
		if parts[-1] == last_part:
			parts.reverse()
	last_part = parts.pop_back()
	return last_part

func _add_trap(side_of_trap: int, from: float, length: float, kind: Trap) -> void:
	holes.append({"side": side_of_trap, "from": from, "to": from + length, "kind": kind, "passed": false, "touched": false, "left": 0.0, "fallen": 0.0})
	built_to = from + length
	last_side = side_of_trap
	if kind == Trap.LOOSE:
		return
	var y := CEILING + FEET if side_of_trap > 0 else FLOOR - FEET
	for i in int(length / 60.0):
		gems.append({"at": Vector2(from + 30 + i * 60, y), "seed": randf(), "gone": false})

func _build_steady(count: int, speed: float) -> void:
	var one := _top_pace() * speed
	for i in count:
		var is_same := randf() < 0.2
		var time: float = 0.2 if is_same else by_level([0.36, 0.27, 0.2, 0.13]) + randf_range(0.0, 0.16)
		if not is_same and randf() < by_level([0.15, 0.25, 0.35, 0.45]):
			time += 0.42
			_add_fire(built_to + one * time * 0.5, 0.0, 0.0)
		var is_gap := randf() < 0.5
		var length := randf_range(90, 220) if is_gap else 34.0 * randi_range(1, 4)
		_add_trap(last_side if is_same else -last_side, built_to + one * time, length, Trap.GAP if is_gap else Trap.SPIKES)

func _build_zigzag() -> void:
	var one := _top_pace()
	var kind := Trap.GAP if randf() < 0.5 else Trap.SPIKES
	built_to += one * 0.3
	for i in by_level([4, 5, 6, 7]):
		var from: float = built_to + one * by_level([0.14, 0.09, 0.05, 0.02])
		gems.append({"at": Vector2(from - one * 0.1, MIDDLE), "seed": randf(), "gone": false})
		_add_trap(-last_side, from, one * 0.4, kind)

func _build_rollers() -> void:
	var one := _top_pace()
	var rolling: float = by_level([110.0, 130.0, 150.0, 170.0])
	built_to += one * 0.35
	for i in by_level([4, 5, 6, 7]):
		var is_same := randf() < 0.25
		var which := last_side if is_same else -last_side
		var starts := built_to - one * 1.7
		rollers.append({"at": built_to + rolling * 1.7, "side": which, "speed": rolling, "starts": starts, "passed": false})
		last_side = which
		built_to += one * (by_level([0.6, 0.5, 0.43, 0.38]) + randf_range(0.0, 0.1))

func _build_swinging() -> void:
	var one := _top_pace()
	built_to += one * 0.4
	for i in by_level([4, 5, 6, 7]):
		_add_fire(built_to, SWING, by_level([2.4, 2.8, 3.2, 3.6]))
		built_to += one * by_level([0.62, 0.53, 0.46, 0.41])

func _build_pads() -> void:
	var one := _top_pace()
	built_to += one * 0.3
	for i in by_level([2, 2, 3, 3]):
		for which in [1, -1]:
			pads.append({"at": built_to, "side": which, "used": false})
		var which_trap := 1 if randf() < 0.5 else -1
		_add_trap(which_trap, built_to + one * (FLIP_TIME + by_level([0.38, 0.3, 0.24, 0.19])), one * 0.3, Trap.SPIKES)
		built_to += one * by_level([0.36, 0.3, 0.25, 0.2])

func _build_loose() -> void:
	var one := _top_pace()
	var length := one * 0.95
	built_to += one * 0.2
	var from := built_to
	for i in by_level([3, 3, 4, 5]):
		for which in [1, -1]:
			_add_trap(which, from + length * i + (length * 0.5 if which < 0 else 0.0), length, Trap.LOOSE)
			holes[-1].left = by_level([0.66, 0.58, 0.5, 0.44])
	built_to = from + length * (by_level([3, 3, 4, 5]) + 0.5)

func _build_rush() -> void:
	built_to += _top_pace() * 0.2
	var from := built_to
	built_to += _top_pace() * 0.35
	_build_steady(by_level([4, 5, 6, 7]), RUSH)
	rushes.append({"from": from, "to": built_to})

func _add_fire(x: float, swing: float, pace_of_swing: float) -> void:
	fires.append({"at": Vector2(x, MIDDLE), "seed": randf(), "swing": swing, "pace": pace_of_swing, "passed": false})

func on_press() -> void:
	if played > 0.15:
		wants_flip = EARLY_PRESS

func play(delta: float) -> void:
	if Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("move_down"):
		on_press()
	var is_rushing := _is_rushing()
	pace = move_toward(pace, _top_pace() * (RUSH if is_rushing else 1.0), (700.0 if is_rushing else 220.0) * delta)
	wants_flip = maxf(0.0, wants_flip - delta)
	hero_at.x += pace * delta
	_move_traps(delta)
	if flying_out > 0.0:
		_fly_out(delta)
	else:
		_run(delta)
		_check_dangers()
	for shown in gems:
		if flying_out <= 0.0 and shown.at.distance_to(hero_at) < 36.0:
			shown.gone = true
			sparks(shown.at, 10, [LIGHT_TEAL, TEAL, Color.WHITE], 30)
			sound("smash", 1.5 + 0.03 * mini(streak, 20), -11.0)
	gems = gems.filter(func(shown): return not shown.gone and shown.at.x > view_x - 60)
	for hole in holes:
		_check_passed(hole, hole.to + 20)
	for fired in fires:
		_check_passed(fired, fired.at.x + 30)
	for roller in rollers:
		_check_passed(roller, roller.at + 30)
	holes = holes.filter(func(hole): return hole.to > view_x - 60)
	fires = fires.filter(func(shown): return shown.at.x > view_x - 60)
	rollers = rollers.filter(func(roller): return roller.at > view_x - 60)
	pads = pads.filter(func(pad): return pad.at > view_x - 60)
	rushes = rushes.filter(func(rush): return rush.to > view_x - 60)
	_build()
	view_x = hero_at.x - lerpf(start_x, size.x * 0.26, minf(1.0, played))
	turn = lerp_angle(turn, 0.0 if side > 0 else PI, minf(1.0, delta * 15.0))
	trail.push_front({"at": hero_at, "turn": turn})
	if trail.size() > 12:
		trail.pop_back()

func _move_traps(delta: float) -> void:
	for roller in rollers:
		if hero_at.x > roller.starts:
			roller.at -= roller.speed * delta
	for hole in holes:
		if hole.kind != Trap.LOOSE:
			continue
		if hole.touched:
			hole.left -= delta
		if hole.left <= 0.0:
			if hole.fallen == 0.0:
				sound("smash", 0.55, -9.0)
			hole.fallen += delta

func _check_passed(trap: Dictionary, end: float) -> void:
	if trap.passed or hero_at.x < end:
		return
	trap.passed = true
	if flying_out <= 0.0 and safe_for <= 0.0:
		_pass()

func _pass() -> void:
	passed += 1
	streak += 1
	if streak % 10 == 0:
		bonus(4, "%d in a row" % streak, hero_at)
	elif level < 2 or streak % 3 != 0:
		reward(1, hero_at)

func _flip(push: float) -> void:
	side = -side
	on_plate = false
	wants_flip = 0.0
	fall = push * side
	sound("move", 1.3 if side < 0 else 1.0, -3.0)
	sparks(hero_at + Vector2(0, -side * FEET), 10, ICE, 30)

func _run(delta: float) -> void:
	if on_plate and wants_flip > 0.0:
		_flip(170.0)
	for pad in pads:
		if on_plate and not pad.used and pad.side == side and absf(pad.at - hero_at.x) < 14.0:
			pad.used = true
			_flip(260.0)
			ring(hero_at + Vector2(0, -side * FEET), 46, Color(LIGHT_TEAL, 0.8))
	var plate := FLOOR - FEET if side > 0 else CEILING + FEET
	var hole := _hole_at(hero_at.x)
	var is_open: bool = not hole.is_empty() and (hole.kind == Trap.GAP or hole.fallen > 0.0)
	if not on_plate or is_open:
		on_plate = false
		fall = clampf(fall + side * FALL * delta, -FASTEST, FASTEST)
		var was_past := (hero_at.y - plate) * side
		hero_at.y += fall * delta
		var past := (hero_at.y - plate) * side
		if past >= 0.0 and not is_open and (was_past <= 0.0 or past < 24.0):
			_touch_down(plate)
		elif past > 70.0:
			_fail()
	if not on_plate or hole.is_empty():
		return
	if hole.kind == Trap.LOOSE:
		hole.touched = true
	elif hole.kind == Trap.SPIKES and safe_for <= 0.0:
		_fail()

func _check_dangers() -> void:
	if safe_for > 0.0:
		return
	var is_hit := fires.any(func(shown): return _fire_place(shown).distance_to(hero_at) < 38.0)
	is_hit = is_hit or rollers.any(func(roller): return _roller_place(roller).distance_to(hero_at + Vector2(0, FEET - ROLLER) * roller.side) < 31.0)
	if is_hit:
		_fail()

func _roller_place(roller: Dictionary) -> Vector2:
	return Vector2(roller.at, FLOOR - ROLLER if roller.side > 0 else CEILING + ROLLER)

func _fire_place(shown: Dictionary) -> Vector2:
	return shown.at + Vector2(0, sin(clock * maxf(shown.pace, 3.0) + shown.seed * 9.0) * maxf(shown.swing, 7.0))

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
	var coming := holes.filter(func(hole): return hole.to > hero_at.x and hole.kind != Trap.LOOSE)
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
	_paint_rushes()
	_paint_plates(1)
	_paint_plates(-1)
	_paint_pads()
	for shown in gems:
		gem(shown.at, shown.seed)
	for shown in fires:
		_paint_fire(shown)
	for roller in rollers:
		_paint_roller(roller)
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
		if hole.kind == Trap.SPIKES:
			continue
		_paint_plate(from, hole.from, which, y)
		from = hole.to
		if hole.kind == Trap.LOOSE:
			_paint_loose(hole, which, y)
		else:
			glow(Vector2(hole.from, y + which * 20), 46, RED, 0.3)
			glow(Vector2(hole.to, y + which * 20), 46, RED, 0.3)
	_paint_plate(from, view_x + size.x + 20.0, which, y)
	for hole in holes:
		if hole.side == which and hole.kind == Trap.SPIKES:
			_paint_spikes(hole, which, y)

func _paint_plate(from: float, to: float, which: int, y: float) -> void:
	from = maxf(from, view_x - 20.0)
	to = minf(to, view_x + size.x + 20.0)
	if to <= from:
		return
	var depth := size.y - FLOOR if which > 0 else CEILING
	var place := Rect2(roundf(from - view_x), y if which > 0 else 0.0, roundf(to - from), depth)
	_canvas.draw_rect(place, PLATE_DARK)
	var seam := floorf(from / 48.0) * 48.0
	while seam < to:
		_paint_panel(seam, from, to, which, y, depth)
		seam += 48.0
	_canvas.draw_rect(Rect2(place.position.x, y - (0 if which > 0 else 4), place.size.x, 4), PLATE_EDGE)
	_canvas.draw_rect(Rect2(place.position.x, y + (4 if which > 0 else -7), place.size.x, 3), PLATE_GLOW)

func _paint_panel(seam: float, from: float, to: float, which: int, y: float, depth: float) -> void:
	var left := maxf(seam + 2.0, from)
	var right := minf(seam + 46.0, to)
	if right > left:
		var top := y + 9.0 if which > 0 else 0.0
		_canvas.draw_rect(Rect2(roundf(left - view_x), top, roundf(right - left), depth - 9.0), PLATE)
		_canvas.draw_rect(Rect2(roundf(left - view_x), top if which > 0 else depth - 11.0, roundf(right - left), 2), PLATE_LIGHT)
	var has_light := int(seam / 48.0) % 2 == 0 and seam + 30.0 < to and seam + 18.0 > from
	if has_light:
		var corner := Vector2(roundf(seam + 18.0 - view_x), y + 16.0 if which > 0 else depth - 28.0)
		_canvas.draw_rect(Rect2(corner, Vector2(12, 12)), PLATE_DARK)
		_canvas.draw_rect(Rect2(corner + Vector2(3, 3), Vector2(6, 6)), PLATE_GLOW)

func _paint_loose(hole: Dictionary, which: int, y: float) -> void:
	var drop: float = hole.fallen * hole.fallen * 900.0
	if drop > 90.0:
		return
	var is_shaking: bool = hole.touched and hole.fallen == 0.0
	var color := RED.lerp(GOLD, clampf(hole.left / 0.5, 0.0, 1.0)) if hole.touched else PLATE_EDGE
	var x: float = hole.from + 2.0
	while x < hole.to - 8.0:
		var wide := minf(28.0, hole.to - x - 2.0)
		var jump := sin(clock * 55.0 + x) * 1.5 if is_shaking else 0.0
		var top := y + which * (drop * (1.0 + 0.4 * sin(x)) + jump)
		var place := Rect2(roundf(x - view_x), roundf(top if which > 0 else top - 14.0), wide, 14)
		_canvas.draw_rect(place, Color(PLATE, 1.0 - drop / 90.0))
		_canvas.draw_rect(Rect2(place.position.x, roundf(top - (0 if which > 0 else 3)), wide, 3), Color(color, 1.0 - drop / 90.0))
		x += 32.0

func _paint_fire(shown: Dictionary) -> void:
	if shown.swing > 0.0:
		var x := roundf(shown.at.x - view_x)
		for i in 9:
			_canvas.draw_rect(Rect2(x - 1, MIDDLE - SWING + i * SWING / 4.0 - 1, 2, 3), Color("ff9a8c", 0.75))
	fire(_fire_place(shown), PI, shown.seed)

func _paint_roller(roller: Dictionary) -> void:
	var at := _roller_place(roller)
	glow(at, 46, RED, 0.5)
	var middle := to_screen(at).round()
	var turned: float = -roller.at / ROLLER * roller.side
	for i in 8:
		var way := Vector2.from_angle(turned + i * TAU / 8.0)
		var aside := way.orthogonal() * 4.0
		_canvas.draw_colored_polygon(PackedVector2Array([middle + way * 12.0 + aside, middle + way * 12.0 - aside, middle + way * (ROLLER + 3.0)]), RED)
	_canvas.draw_circle(middle, 14.0, RED)
	_canvas.draw_circle(middle, 10.0, Color("5a1023"))
	_canvas.draw_circle(middle + Vector2.from_angle(turned) * 5.0, 2.5, Color("ff9a8c"))

func _paint_pads() -> void:
	for pad in pads:
		var y := FLOOR if pad.side > 0 else CEILING
		var x := roundf(pad.at - view_x)
		var color := Color("394c62") if pad.used else TEAL
		glow(Vector2(pad.at, y), 46, color, 0.5)
		_canvas.draw_rect(Rect2(x - 17, y - (5 if pad.side > 0 else 0), 34, 5), color)
		for i in 2:
			var tip: float = y - pad.side * (14.0 + fposmod(clock * 26.0 + i * 11.0, 22.0))
			_canvas.draw_polyline([Vector2(x - 6, tip + pad.side * 5), Vector2(x, tip), Vector2(x + 6, tip + pad.side * 5)], Color(color, 0.8), 2.0)

func _paint_rushes() -> void:
	for rush in rushes:
		var from := maxf(rush.from, view_x - 20.0)
		var to := minf(rush.to, view_x + size.x + 20.0)
		if to <= from:
			continue
		var x := ceilf(from / 36.0) * 36.0
		while x < to:
			for y in [CEILING + 9.0, FLOOR - 9.0]:
				var tip := roundf(x - view_x)
				_canvas.draw_polyline([Vector2(tip - 5, y - 5), Vector2(tip, y), Vector2(tip - 5, y + 5)], Color(LIGHT_TEAL, 0.35 + 0.35 * sin(clock * 12.0 - x * 0.05)), 2.0)
			x += 36.0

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
		hero_move("win", hero_at)
		return
	if not on_plate and phase == Phase.PLAYING:
		for i in range(trail.size() - 1, 0, -3):
			hero_shadow("mid", 5, trail[i].at, trail[i].turn, side < 0, Color(TEAL, 0.22 - 0.015 * i))
	glow(hero_at, 46, RED if hurt_for > 0.0 else TEAL, 0.35)
	var is_flipped := absf(wrapf(turn, -PI, PI)) > PI / 2.0
	if phase == Phase.READY:
		hero("idle", int(clock * 6.0) % 7, hero_at - Vector2(0, 6))
	elif on_plate:
		hero_move("hit" if hurt_for > 0.0 else "magnet", hero_at, turn, is_flipped)
		if randf() < 0.35:
			sparks(hero_at + Vector2(-10, side * FEET), 1, [EDGE, Color("cbdbfc")], 14)
	else:
		hero("mid", 5, hero_at, turn, is_flipped)
	if safe_for > 0.0:
		dashed_circle(hero_at, 42)
