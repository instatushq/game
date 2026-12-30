extends MovingGame

const FEET: float = 38.0
const IDLE_LIFT: float = 6.0
const RUN: float = 250.0
const JUMP: float = 300.0
const LEAVE_TIME: float = 0.4

var hero_at: Vector2
var speed: Vector2
var on: Dictionary = {}
var last: Dictionary = {}
var angle: float = -PI / 2.0
var run: float = 0.0
var air_for: float = 0.0
var turn: float = 0.0
var planets: Array[Dictionary] = []
var gems: Array[Dictionary] = []
var visited: int = 0
var streak: int = 0
var fires: Array[Dictionary] = []
var next_fire: float = 6.0
var trail: Array[Vector2] = []

func setup() -> void:
	first_press_only_starts = true
	planets = []
	_add_planet(Vector2(maxf(size.x * 0.3, 128.0), 196), 40.0, false)
	planets[0].visited = true
	on = planets[0]
	last = on
	_place_on()
	view_x = 0.0
	_add_ahead()

func _add_planet(at: Vector2, radius: float, red: bool) -> void:
	planets.append({"at": at, "r": radius, "red": red, "stood": 0.0, "visited": false, "gone": false, "seed": randf(), "plates": null})

func _add_ahead() -> void:
	while _furthest() < hero_at.x + size.x * 1.2:
		var from: Dictionary = planets.filter(func(planet): return not planet.red)[-1]
		var radius := _next_radius()
		var way := Vector2.from_angle(randf_range(-0.75, 0.75))
		var gap: float = from.r + radius + randf_range(84, by_level([108, 120, 130, 140]))
		var at: Vector2 = from.at + way * gap
		if at.y < 105 or at.y > 275:
			at.y = from.at.y - way.y * gap
		var is_first := planets.size() == 1
		at.y = clampf(at.y, 105, 200 if is_first else 275)
		_add_planet(at, radius, false)
		if is_first:
			continue
		for i in randi_range(0, 2):
			gems.append({"at": at + Vector2.from_angle(randf_range(0.4, 2.7) + i * 0.7) * (radius + 36.0), "seed": randf(), "gone": false})
		if randf() < by_level([0.2, 0.4, 0.55, 0.7]):
			var side := -1.0 if at.y > 190 else 1.0
			var red_at: Vector2 = (from.at + at) / 2.0 + Vector2(0, side * randf_range(105, 130))
			if planets.all(func(planet): return planet.at.distance_to(red_at) > planet.r + 62.0):
				_add_planet(red_at, randf_range(16, 24), true)

## Small, middle and giant planets take turns, so no two jumps feel the same.
func _next_radius() -> float:
	var middle: float = by_level([38.0, 35.0, 31.0, 28.0])
	return middle * [0.68, 1.0, 1.45].pick_random() * randf_range(0.94, 1.06)

func _furthest() -> float:
	return planets.filter(func(planet): return not planet.red)[-1].at.x

func _place_on() -> void:
	hero_at = on.at + Vector2.from_angle(angle) * (on.r + FEET)
	turn = angle + PI / 2.0

func idle(_delta: float) -> void:
	_place_on()

func on_press() -> void:
	if on.is_empty() or phase != Phase.PLAYING:
		return
	var out := Vector2.from_angle(angle)
	speed = out * JUMP + out.orthogonal() * -run * 0.75
	_leave()
	sound("move", 1.2, -4.0)

func _leave() -> void:
	last = on
	on = {}
	air_for = 0.0

func play(delta: float) -> void:
	for planet in planets:
		planet.gone = planet.gone or planet.at.x < view_x - 160
	if on.is_empty():
		_fly(delta)
	else:
		_run(delta)
	_run_fires(delta)
	for shown in gems:
		if shown.at.distance_to(hero_at) < 32.0:
			shown.gone = true
			take_gem(shown.at)
	gems = gems.filter(func(shown): return not shown.gone and shown.at.x > view_x - 60)
	planets = planets.filter(func(planet): return not planet.gone)
	_add_ahead()
	view_x = lerpf(view_x, hero_at.x - size.x * 0.34, minf(1.0, delta * 4.0))
	trail.push_front(hero_at)
	if trail.size() > 10:
		trail.pop_back()

func _run(delta: float) -> void:
	var goal: float = keys.angle() if uses_keys else (aim() - on.at).angle()
	var away := angle_difference(angle, goal)
	var wanted := clampf(away * on.r * 9.0, -RUN, RUN)
	if uses_keys and keys == Vector2.ZERO:
		wanted = 0.0
	run = move_toward(run, wanted, 1500.0 * delta)
	angle += run / (on.r + FEET * 0.4) * delta
	_place_on()
	if absf(run) > 120.0 and randf() < 0.3:
		sparks(on.at + Vector2.from_angle(angle) * on.r, 1, [EDGE, Color("cbdbfc")], 16)
	on.stood += delta
	if on.stood < _crack_time():
		return
	var broken := on
	broken.gone = true
	explosion(broken.at, EXPLOSION, broken.r / 26.0)
	sparks(broken.at, 40, ICE, 70)
	sound("blast", 1.0, -6.0)
	streak = 0
	mistake(hero_at)
	var next := _next_planet(hero_at.x)
	speed = (next.at - hero_at).normalized() * 330.0
	_leave()

func _crack_time() -> float:
	return by_level([2.5, 2.0, 1.6, 1.3])

func _next_planet(x: float) -> Dictionary:
	for planet in planets:
		if not planet.red and not planet.gone and planet.at.x > x + 20.0:
			return planet
	return planets[-1]

func _pull_at(at: Vector2, time: float) -> Vector2:
	var pull := Vector2.ZERO
	var strength: float = by_level([560.0, 480.0, 420.0, 370.0])
	var reach: float = by_level([172.0, 150.0, 132.0, 118.0])
	for planet in planets:
		if planet.gone or (is_same(planet, last) and time < LEAVE_TIME):
			continue
		var gap: float = planet.at.distance_to(at) - planet.r
		pull += (planet.at - at).normalized() * strength * clampf(1.0 - gap / reach, 0.0, 1.0)
	return pull

func _is_touching(planet: Dictionary, at: Vector2, time: float) -> bool:
	if planet.gone or (is_same(planet, last) and time < LEAVE_TIME):
		return false
	return at.distance_to(planet.at) <= planet.r + FEET

func _fly(delta: float) -> void:
	air_for += delta
	speed = (speed + _pull_at(hero_at, air_for) * delta).limit_length(430.0)
	hero_at += speed * delta
	turn = lerp_angle(turn, speed.angle() + PI / 2.0, minf(1.0, delta * 7.0))
	for planet in planets:
		if not _is_touching(planet, hero_at, air_for):
			continue
		if planet.red:
			_burn(planet)
		else:
			_land(planet)
		return
	if not Rect2(view_x - 60, -70, size.x + 120, size.y + 140).has_point(hero_at) or air_for > 3.5:
		_catch()

func _run_fires(delta: float) -> void:
	next_fire -= delta
	if next_fire <= 0.0:
		next_fire = by_level([5.0, 3.4, 2.5, 1.8])
		var from := Vector2(view_x + size.x * randf_range(0.6, 1.1), -40.0 if randf() < 0.5 else size.y + 40.0)
		var goal := hero_at + Vector2(randf_range(0, 110), 0)
		fires.append({"at": from, "speed": (goal - from).normalized() * by_level([115.0, 135.0, 155.0, 175.0]), "seed": randf(), "gone": false})
	for moving in fires:
		moving.at += moving.speed * delta
		moving.gone = not Rect2(view_x - 80, -80, size.x * 1.3 + 80, size.y + 160).has_point(moving.at)
		if safe_for <= 0.0 and moving.at.distance_to(hero_at) < 34.0:
			moving.gone = true
			streak = 0
			sparks(hero_at, 30, FLAME, 50)
			mistake(hero_at)
	fires = fires.filter(func(moving): return not moving.gone)

func _land(planet: Dictionary) -> void:
	on = planet
	angle = (hero_at - planet.at).angle()
	run = speed.dot(Vector2.from_angle(angle).orthogonal()) * -0.6
	sound("smash", 0.9 + 0.06 * mini(streak, 10), -6.0)
	sparks(planet.at + Vector2.from_angle(angle) * planet.r, 14, ICE, 34)
	if planet.visited:
		return
	planet.visited = true
	visited += 1
	streak += 1
	if streak % 5 == 0:
		bonus(3, "%d planets in a row" % streak, hero_at)
	else:
		reward(1, hero_at)

func _burn(planet: Dictionary) -> void:
	var out: Vector2 = (hero_at - planet.at).normalized()
	hero_at = planet.at + out * (planet.r + FEET + 2.0)
	speed = out * 280.0
	last = planet
	air_for = 0.0
	streak = 0
	sparks(hero_at, 26, FLAME, 50)
	if safe_for <= 0.0:
		mistake(hero_at)

func _catch() -> void:
	streak = 0
	on = _next_planet(minf(hero_at.x, last.at.x))
	on.stood = 0.0
	on.visited = true
	angle = -PI / 2.0
	run = 0.0
	_place_on()
	mistake(hero_at)

func on_good_finish() -> void:
	celebrate(hero_at)

func result_words() -> String:
	return score_words(Issue.count_of(visited, "planet"), "fall")

func result_place() -> Vector2:
	return below_hero(hero_at)

func paint() -> void:
	for planet in planets:
		_paint_planet(planet)
	for shown in gems:
		gem(shown.at, shown.seed)
	for shown in fires:
		fire(shown.at, shown.speed.angle(), shown.seed)
	if not on.is_empty() and phase in [Phase.READY, Phase.PLAYING]:
		_paint_way()
	_paint_hero()
	paint_effects()
	paint_bonus(hero_at)
	if phase == Phase.READY:
		low_hint([[false, "Move to run"], [true, "Press to jump"]])

func _paint_planet(planet: Dictionary) -> void:
	var at := to_screen(planet.at)
	if at.x < -80 or at.x > size.x + 80:
		return
	var cracked: float = clampf(planet.stood / _crack_time(), 0.0, 1.0)
	if cracked > 0.6 and phase == Phase.PLAYING:
		at += Vector2(sin(clock * 60.0), 0) * (cracked - 0.6) * 5.0
	var light := TEAL if planet.visited else EDGE
	if planet.red:
		light = RED
	var reach := 62 if planet.r > 26 else 46
	glow(planet.at, reach, light, 0.45)
	if cracked > 0.0:
		if planet.plates == null:
			planet.plates = PlanetPlates.new(planet.seed)
		glow(planet.at, reach, LIGHT_TEAL, cracked * (0.42 + 0.08 * sin(clock * 9.0)))
		planet.plates.paint(_canvas, at, planet.r, cracked, light)
	else:
		_paint_whole(at, planet.r, light, planet.red)
	for i in 4:
		var spot: Vector2 = Vector2.from_angle(planet.seed * TAU + i * 1.9) * planet.r * (0.25 + 0.13 * i)
		_canvas.draw_circle(at + spot, planet.r * (0.09 + 0.03 * (i % 3)), Color(0, 0, 0, 0.22))

func _paint_whole(at: Vector2, radius: float, light: Color, is_red: bool) -> void:
	_canvas.draw_circle(at, radius, Color("5a1023") if is_red else PlanetPlates.DARK)
	_canvas.draw_circle(at + PlanetPlates.LIT_AT * radius, radius * PlanetPlates.LIT_SIZE, Color("a02a3a") if is_red else PlanetPlates.LIT)
	_canvas.draw_arc(at, radius, 0, TAU, 48, light, 2.0)

func _paint_way() -> void:
	var at := hero_at
	var out := Vector2.from_angle(angle)
	var moving := out * JUMP + out.orthogonal() * -run * 0.75
	var was := last
	last = on
	for i in 34:
		moving = (moving + _pull_at(at, i * 0.03) * 0.03).limit_length(430.0)
		at += moving * 0.03
		if i % 2 == 0:
			_canvas.draw_rect(Rect2(to_screen(at).round(), Vector2(2, 2)), Color(LIGHT_TEAL, 0.8 * (1.0 - i / 38.0)))
		if planets.any(func(planet): return _is_touching(planet, at, (i + 1) * 0.03)):
			break
	last = was

func _paint_hero() -> void:
	var left := not on.is_empty() and run < -20.0
	for i in range(trail.size() - 1, 0, -2):
		if on.is_empty():
			hero_shadow("mid", 5, trail[i], turn, left, Color(TEAL, 0.22 - 0.02 * i))
	glow(hero_at, 46, RED if hurt_for > 0.0 else TEAL, 0.3)
	if celebrating():
		hero_move("win", hero_at, turn if not on.is_empty() else 0.0)
	elif hurt_for > 0.0:
		hero_move("hit", hero_at, turn, left)
	elif on.is_empty():
		hero("mid", 5, hero_at, turn)
	else:
		var out := Vector2.from_angle(angle)
		if absf(run) > 30.0:
			hero_move("surf", hero_at, turn, left)
		else:
			hero("idle", int(clock * 6.0) % 7, hero_at + out * IDLE_LIFT, turn)
	if safe_for > 0.0:
		dashed_circle(hero_at, 42)
