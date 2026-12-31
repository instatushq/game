extends MiniGame

const SATELLITES := preload("res://assets/issues/possible_issues/shared/sprites/satellites.png")
const SATELLITE_GLOW := Color("2684ce")
const SATELLITE_PACES: Array[float] = [6.0, 3.0, 3.0, 4.0, 5.0, 8.0, 6.0]
const FALLING_FAST: float = 260.0
const SATELLITE_FRAMES: int = 8
const DRIFT: float = 16.0
const HELD_DRIFT: float = 0.35
const FIRE_WALL := preload("res://assets/issues/possible_issues/shared/sprites/fire_wall.png")
const BLUE_BARREL := preload("res://assets/issues/possible_issues/barrel invader/barrels/slot/holo1.png")
const RED_BARREL := preload("res://assets/issues/possible_issues/barrel invader/barrels/tnt/tnt barrels.png")
const BARREL_CELL := Rect2(0, 0, 34, 40)
const WALL_FIRES := [[-34, 18], [-6, 44], [-30, 74], [4, 98], [-22, 126], [8, 152], [-26, 178], [2, 206], [-30, 232], [-2, 258], [-26, 286], [4, 312], [-28, 338], [0, 364]]

const GRAVITY: float = 620.0
const TOP_SPEED: float = 520.0
const REACH: float = 235.0
const ROPE_MIN: float = 78.0
const HOOK := Vector2(0, 23)
const HAND := Vector2(4, -16)
const CLEAN_SWINGS: int = 5
const SHORTEST_SWING: float = 0.2
const THROW_TIME: float = 0.09
const SLACK: float = 1.05
const STIFFNESS: float = 250.0
const BOUNCE_LOSS: float = 9.0
const MOST_STRETCH: float = 1.16
const LET_GO_PUSH: float = 62.0
const MOST_LEAN: float = 0.75

@export var barrel_power: int = 4

var hero_at: Vector2
var speed: Vector2
var satellites: Array[Vector2] = []
var satellite_looks: Dictionary[Vector2, Dictionary] = {}
var barrels: Array[Dictionary] = []
var hooked: bool = false
var hook_at: Vector2
var last_hook: Vector2
var furthest_swing: float = -INF
var rope: float = 0.0
var rope_time: float = 0.0
var thrown_for: float = 0.0
var lean: float = 0.0
var swing_rope: SwingRope
var old_ropes: Array[SwingRope] = []
var hanging_after_fall: bool = false
var caught_for: float = 0.0
var swings: int = 0
var clean_swings: int = 0
var wall_x: float = 0.0
var ghosts: Array[Vector2] = []

func setup() -> void:
	bonus_top = 200.0
	hero_at = Vector2(size.x * 0.36, 214)
	satellites = []
	satellite_looks = {}
	_add_satellite(hero_at + Vector2(42, -138))
	_add_satellite(hero_at + Vector2(190, -104))
	barrels = []
	last_hook = satellites[0]
	furthest_swing = -INF
	wall_x = -60.0
	view_x = 0.0
	_add_ahead()
	barrels = barrels.filter(func(barrel): return barrel.at.x > hero_at.x + 190)

func idle(delta: float) -> void:
	_move_satellites(delta)
	hero_at.y = 214 + roundf(sin(clock * 2.5) * 3.0)

func advance(delta: float) -> void:
	super(delta)
	_move_ropes(delta)

## Without a press, the first rope swings them on by itself.
func on_start() -> void:
	if holding:
		return
	on_press()
	hanging_after_fall = true

func on_press() -> void:
	if hanging_after_fall:
		hanging_after_fall = false
		return
	if hooked:
		return
	var next := _next_satellite()
	if next == Vector2.INF:
		return
	if speed == Vector2.ZERO:
		speed = Vector2(210, 0)
	hooked = true
	hook_at = next
	last_hook = next
	rope_time = 0.0
	_throw_rope()
	sound("move", 1.3, -4.0)

func on_release() -> void:
	if not hooked or hanging_after_fall:
		return
	_drop_rope()
	if rope_time < SHORTEST_SWING:
		return
	if speed.y < 0:
		speed += speed.normalized() * LET_GO_PUSH
	sound("move", 0.9, -8.0)
	_count_swing()

func _throw_rope() -> void:
	thrown_for = 0.0
	swing_rope = SwingRope.new(_hand(), _rope_top())

func _catch_rope() -> void:
	rope = maxf(ROPE_MIN, hero_at.distance_to(hook_at) * SLACK)

func _drop_rope() -> void:
	hooked = false
	if swing_rope == null:
		return
	swing_rope.let_go()
	old_ropes.append(swing_rope)
	swing_rope = null

func _is_rope_flying() -> bool:
	return thrown_for < THROW_TIME

func _rope_top() -> Vector2:
	return _drawn_at(hook_at) + HOOK

func _hand() -> Vector2:
	return hero_at + HAND.rotated(lean)

func _count_swing() -> void:
	if last_hook.x <= furthest_swing:
		return
	furthest_swing = last_hook.x
	swings += 1
	clean_swings += 1
	if clean_swings % CLEAN_SWINGS == 0:
		bonus(CLEAN_SWINGS, "%d swings, no falls" % clean_swings, hero_at)

func play(delta: float) -> void:
	if holding and not hooked:
		on_press()
	for i in 4:
		_swing(delta / 4.0)
	_lean(delta)
	caught_for = maxf(0.0, caught_for - delta)
	if hanging_after_fall and hero_at.x > hook_at.x + 62 and speed.y < 0:
		_let_swing_on()
	speed = speed.limit_length(TOP_SPEED)
	_touch_barrels()
	_add_ahead()
	_move_satellites(delta)
	var pace: float = lerpf(by_level([115, 160, 185, 210]), by_level([180, 245, 280, 315]), played / duration)
	wall_x = maxf(wall_x + pace * delta, hero_at.x - size.x * 0.62)
	if hero_at.y > SCREEN_HEIGHT + 30:
		_catch_fall()
	elif hero_at.x < wall_x + 14 and safe_for <= 0.0:
		_burn()
	_follow(delta)
	ghosts.push_front(hero_at)
	if ghosts.size() > 11:
		ghosts.pop_back()

func _swing(step: float) -> void:
	speed.y += GRAVITY * step
	hero_at += speed * step
	if not hooked:
		return
	if _is_rope_flying():
		thrown_for += step
		if not _is_rope_flying():
			_catch_rope()
		return
	rope_time += step
	rope = maxf(ROPE_MIN, rope - 46.0 * step)
	var away := (hero_at - hook_at).normalized()
	var stretch := hero_at.distance_to(hook_at) - rope
	if stretch <= 0.0:
		return
	speed -= away * stretch * STIFFNESS * step
	speed -= away * speed.dot(away) * minf(1.0, BOUNCE_LOSS * step)
	if stretch > rope * (MOST_STRETCH - 1.0):
		hero_at = hook_at + away * rope * MOST_STRETCH
		speed -= away * maxf(0.0, speed.dot(away))
	speed += speed.normalized() * 215.0 * step

## His body follows the rope, and rights itself in the air.
func _lean(delta: float) -> void:
	var wanted := clampf(speed.x / TOP_SPEED * 0.35, -0.3, 0.35)
	if hooked and not _is_rope_flying():
		wanted = clampf((hook_at - hero_at).angle() + PI / 2.0, -MOST_LEAN, MOST_LEAN)
	lean = lerpf(lean, wanted, minf(1.0, delta * 12.0))

func _move_ropes(delta: float) -> void:
	for old in old_ropes:
		old.fall(delta, old.top)
	old_ropes = old_ropes.filter(func(old): return not old.is_gone())
	if swing_rope == null:
		return
	if phase == Phase.PLAYING and _is_rope_flying():
		swing_rope.fly(_hand(), _rope_top(), thrown_for / THROW_TIME)
		return
	var slack := rope - hero_at.distance_to(hook_at) if phase == Phase.PLAYING else 6.0
	swing_rope.hang(delta, _rope_top(), _hand(), slack)

func _follow(delta: float) -> void:
	var wanted := hero_at.x - size.x * 0.36 + speed.x * 0.08
	view_x = lerpf(view_x, wanted, minf(1.0, delta * 7.0))

func _next_satellite() -> Vector2:
	var best := Vector2.INF
	var best_gap := INF
	for satellite in satellites:
		var distance := satellite.distance_to(hero_at)
		if satellite.x < hero_at.x - 8 or satellite.y > hero_at.y + 16 or distance > REACH:
			continue
		if absf(distance - 124.0) < best_gap:
			best_gap = absf(distance - 124.0)
			best = satellite
	return best

func _touch_barrels() -> void:
	for barrel in barrels:
		if barrel.gone or hero_at.distance_to(barrel.at) > (28.0 if barrel.red else 38.0):
			continue
		if barrel.red and safe_for > 0.0:
			continue
		barrel.gone = true
		_drop_rope()
		hanging_after_fall = false
		if barrel.red:
			explosion(barrel.at)
			sparks(barrel.at, 44, FLAME, 58)
			sound("blast", 1.2, -6.0)
			speed = Vector2(-40, -190)
			clean_swings = 0
			mistake(hero_at, 1.2)
			continue
		explosion(barrel.at, NUKE_EXPLOSION)
		ring(barrel.at, 42, Color(LIGHT_TEAL, 0.8))
		sparks(barrel.at, 46, ICE, 52)
		sound("smash", 1.2)
		speed = Vector2(maxf(speed.x, 174.0) + 46.0, minf(speed.y * 0.2, 0.0) - 240.0)
		holding = false
		reward(barrel_power, hero_at)
	barrels = barrels.filter(func(barrel): return not barrel.gone and barrel.at.x > view_x - 80)

func _catch_fall() -> void:
	clean_swings = 0
	mistake(Vector2(hero_at.x, SCREEN_HEIGHT - 40), 2.4)
	_hang_from(last_hook)
	caught_for = 1.3
	issue.issue_noted.emit("Got you!", to_screen(hero_at) + Vector2(0, 74), LIGHT_TEAL, 2.0, false)

func _let_swing_on() -> void:
	hanging_after_fall = false
	_drop_rope()
	speed = Vector2(maxf(speed.x, 190.0), -250.0)
	sound("move", 0.9, -8.0)

func _hang_from(satellite: Vector2) -> void:
	hero_at = satellite + Vector2(-10, 112)
	hook_at = satellite
	rope = hero_at.distance_to(hook_at)
	speed = Vector2(250, 0)
	hooked = true
	_throw_rope()
	thrown_for = THROW_TIME
	holding = false
	hanging_after_fall = true
	ghosts.clear()
	wall_x = minf(wall_x, hero_at.x - size.x * 0.42)

func _burn() -> void:
	sparks(hero_at, 26, FLAME, 40)
	clean_swings = 0
	mistake(hero_at, 1.6)
	wall_x = minf(wall_x, hero_at.x - size.x * 0.4)
	speed.x = maxf(speed.x, 200.0)

func _add_ahead() -> void:
	var red_chance: float = by_level([0.1, 0.26, 0.36, 0.46])
	var blue_chance: float = by_level([0.7, 0.55, 0.55, 0.55])
	while satellites[-1].x < hero_at.x + size.x * 1.4:
		var last := satellites[-1]
		var next := Vector2(last.x + randf_range(128, 162), randf_range(62, 142))
		var middle := (last.x + next.x) / 2.0
		if randf() < blue_chance:
			_add_barrel(Vector2(middle + randf_range(-18, 18), randf_range(212, 292)), false)
		if randf() < red_chance:
			_add_barrel(Vector2(middle + randf_range(-36, 36), randf_range(180, 304)), true)
		_add_satellite(next)
	var oldest := minf(view_x - size.x * 0.5, last_hook.x)
	satellites = satellites.filter(func(satellite): return satellite.x >= oldest)

func _add_satellite(at: Vector2) -> void:
	var design := randi() % SATELLITE_PACES.size()
	if not satellites.is_empty() and design == satellite_looks[satellites[-1]].design:
		design = (design + 1) % SATELLITE_PACES.size()
	satellite_looks[at] = {"design": design, "start": randf() * 8.0, "period": randf_range(2.8, 3.8), "calm": 0.0, "held": false, "hooked_for": INF, "free_for": INF}
	satellites.append(at)

func _move_satellites(delta: float) -> void:
	for satellite in satellites:
		var look := satellite_looks[satellite]
		look.hooked_for += delta
		look.free_for += delta
		var held := hooked and satellite == hook_at
		if held != look.held:
			look.held = held
			look["hooked_for" if held else "free_for"] = 0.0
		look.calm = move_toward(look.calm, 1.0 if held else 0.0, delta / 0.6)

## Only the drawing floats; hooking and swinging use the resting place, so the swing stays steady.
func _drawn_at(satellite: Vector2) -> Vector2:
	var look := satellite_looks[satellite]
	var offset: float = sin((clock + look.start) / look.period * TAU) * DRIFT * lerpf(1.0, HELD_DRIFT, smoothstep(0.0, 1.0, look.calm))
	if look.hooked_for < 0.7:
		offset += sin(PI * sqrt(look.hooked_for / 0.7)) * 5.0
	if look.free_for < 0.5:
		offset -= sin(PI * look.free_for / 0.5) * 3.0
	return satellite + Vector2(0, offset)

func _add_barrel(at: Vector2, red: bool) -> void:
	for barrel in barrels:
		if barrel.at.distance_to(at) < 62:
			return
	barrels.append({"at": at, "red": red, "gone": false, "seed": randf() * TAU})

func on_good_finish() -> void:
	if not hooked:
		var closest := satellites[0]
		for satellite in satellites:
			if satellite.distance_to(hero_at) < closest.distance_to(hero_at):
				closest = satellite
		hook_at = closest
	hero_at = Vector2(hook_at.x + 60, clampf(hook_at.y + 144, 180, 230))
	view_x = hero_at.x - size.x * 0.5
	lean = 0.0
	_throw_rope()
	celebrate(hero_at)

func result_words() -> String:
	return score_words(Issue.count_of(swings, "swing"), "fall")

func result_place() -> Vector2:
	return below_hero(hero_at)

func paint() -> void:
	var done := celebrating()
	if not done:
		_paint_wall()
	var next := Vector2.INF if hooked or done else _next_satellite()
	var aimed := _next_after(hook_at) if hooked and not done else next
	for satellite in satellites:
		_paint_satellite(satellite, done or (hooked and satellite == hook_at), satellite == aimed)
	if not done:
		for barrel in barrels:
			_paint_barrel(barrel)
	if next != Vector2.INF:
		var way := _drawn_at(next) + HOOK - hero_at
		for i in 14:
			_canvas.draw_rect(Rect2((to_screen(hero_at + way * (i + 1.0) / 16.0)).round(), Vector2(2, 2)), Color(LIGHT_TEAL, 0.7))
	if caught_for > 0.0:
		_paint_way_on()
	paint_bonus(hero_at)
	_paint_hero(done)
	paint_effects()
	if phase == Phase.READY:
		hint(hero_at + Vector2(60, -20), [[true, "Hold to hook"], [false, "Let go to fly"]])

func _paint_way_on() -> void:
	var strength := minf(1.0, caught_for * 2.0)
	for i in 20:
		var t := i / 19.0
		var at := last_hook + Vector2(20.0 + 118.0 * t, 74.0 + 58.0 * sin(t * 3.1) - t * 26.0)
		_canvas.draw_rect(Rect2(to_screen(at).round(), Vector2(2, 2)), Color(LIGHT_TEAL, (0.85 - 0.5 * t) * strength))
	var tip := to_screen(last_hook + Vector2(134, 42)).round()
	_canvas.draw_rect(Rect2(tip, Vector2(8, 2)), Color(LIGHT_TEAL, strength))
	_canvas.draw_rect(Rect2(tip + Vector2(6, 0), Vector2(2, 8)), Color(LIGHT_TEAL, strength))

func _next_after(satellite: Vector2) -> Vector2:
	for other in satellites:
		if other.x > satellite.x:
			return other
	return Vector2.INF

func _paint_satellite(satellite: Vector2, on: bool, aimed: bool) -> void:
	var at := _drawn_at(satellite)
	var look := satellite_looks[satellite]
	var design: int = look.design
	glow(at, 90 if on else 62, TEAL if on else SATELLITE_GLOW, 0.62 if on else (0.5 if aimed else 0.3))
	if aimed and not on:
		corners(at + Vector2(-1, -2), Vector2(54, 37))
	var frame := int((clock + look.start) * SATELLITE_PACES[design]) % SATELLITE_FRAMES
	var row := design * 2 + (1 if on else 0)
	var tint := Color.WHITE if on or aimed else Color(0.86, 0.86, 0.86)
	sprite(SATELLITES, Rect2(frame * 112, row * 72, 112, 72), at, 0.0, tint)

func _paint_barrel(barrel: Dictionary) -> void:
	var at: Vector2 = barrel.at + Vector2(0, roundf(sin(clock * 3.0 + barrel.seed) * 3.0))
	glow(at, 46, Color("ff4d4f") if barrel.red else Color("2684ce"), 0.36)
	sprite(RED_BARREL if barrel.red else BLUE_BARREL, BARREL_CELL, at)

func _paint_shadow(at: Vector2, color: Color) -> void:
	if hooked:
		hero_move_shadow("swing", at, lean, false, color)
	else:
		hero_shadow("mid", 5, at, lean, false, color)

func _paint_hero(done: bool) -> void:
	if done:
		glow(hero_at, 90, TEAL, 0.45)
		_paint_rope(swing_rope)
		hero_move("win", hero_at)
		return
	for old in old_ropes:
		_paint_rope(old)
	for i in range(ghosts.size() - 1, 0, -2):
		_paint_shadow(ghosts[i], Color(TEAL, 0.24 - 0.02 * i))
	if hooked:
		_paint_rope(swing_rope)
	glow(hero_at, 46, Color("ff4d4f") if hurt_for > 0.0 else TEAL, 0.3)
	var alpha := 0.85 if safe_for > 0.0 else 1.0
	if phase == Phase.READY:
		hero("idle", int(clock * 6.0) % 7, hero_at)
	elif hurt_for > 0.0 or (not hooked and speed.y > FALLING_FAST):
		hero_move("hit", hero_at, lean, false, alpha)
	elif hooked:
		hero_move("swing", hero_at, lean, false, alpha)
	else:
		hero("mid", 5, hero_at, lean, false, alpha)
	if safe_for > 0.0:
		dashed_circle(hero_at + Vector2(3, 6), 42)

func _paint_rope(shown: SwingRope) -> void:
	var points := PackedVector2Array()
	for point in shown.points:
		points.append(to_screen(point).round())
	var strength := shown.strength()
	_canvas.draw_polyline(points, Color(0.1, 0.56, 0.58, 0.35 * strength), 5.0)
	_canvas.draw_polyline(points, Color(TEAL, strength), 3.0)
	_canvas.draw_polyline(points, Color(0.92, 1, 0.98, strength), 1.0)

func _paint_wall() -> void:
	var edge := wall_x - view_x
	if edge < -110:
		return
	var left := roundf(edge - 60.0)
	if left > 0:
		_canvas.draw_rect(Rect2(0, 0, left, size.y), Color("6b1530d9"))
	var drift := roundf(fposmod(clock * 46.0, 375.0))
	_canvas.draw_texture(FIRE_WALL, Vector2(left, -drift))
	_canvas.draw_texture(FIRE_WALL, Vector2(left, 375.0 - drift))
	for i in WALL_FIRES.size():
		var at := Vector2(wall_x + WALL_FIRES[i][0] + sin(clock * 5.0 + i) * 4.0, WALL_FIRES[i][1])
		var frame := (int(clock * 10.0) + i * 3) % 7
		sprite(FIRES[(i + 1) % 2], Rect2(frame * 64, 0, 64, 64), at, 0.55, Color.WHITE, 1.0, true)
	if randf() < 0.6:
		sparks(Vector2(wall_x + 24, randf() * size.y), 1, FLAME, 30)
