extends MovingGame

const SHIP := preload("res://assets/issues/possible_issues/tempest/assets/spaceship-Sheet.png")
const GRAVITY: float = 135.0
const THRUST: float = 345.0
const SOFT: float = 105.0
const SOFTEST: float = 55.0
const FEET: float = 26.0
const TOP: float = 26.0
const CRATER_GAP: float = 74.0

var ship_at: Vector2
var speed: Vector2
var lean: float = 0.0
var start_x: float = 0.0
var rest: float = 0.0
var ground := PackedVector2Array()
var pads: Array[Dictionary] = []
var gems: Array[Dictionary] = []
var fires: Array[Dictionary] = []
var next_fire: float = 5.0
var landings: int = 0
var last_x: float = 0.0
var burning: bool = false

func setup() -> void:
	bonus_top = 60.0
	start_x = maxf(size.x * 0.36, 206.0)
	ship_at = Vector2(start_x, 300.0 - FEET)
	ground = [Vector2(-900, 300), Vector2(ship_at.x - 150, 316), Vector2(ship_at.x - 40, 300), Vector2(ship_at.x + 40, 300)]
	pads = [{"x": ship_at.x, "y": 300.0, "half": 34.0, "gold": false, "done": true}]
	last_x = ship_at.x
	view_x = 0.0
	_add_ahead()

func _add_ahead() -> void:
	while pads[-1].x < ship_at.x + size.x * 1.3:
		var from := ground[-1]
		var gap := randf_range(minf(230.0, size.x * 0.4), minf(390.0, size.x * 0.56))
		var is_gold: bool = randf() < 0.3
		var half := 24.0 if is_gold else float(by_level([38, 34, 30, 27]))
		var height := randf_range(250, 334)
		var hill := minf(from.y, height) - randf_range(20, by_level([70, 95, 120, 140]))
		ground.append(from + Vector2(gap * 0.22, randf_range(-24, 14)))
		ground.append(from + Vector2(gap * 0.5, 0) + Vector2(0, maxf(hill, 128.0) - from.y))
		ground.append(from + Vector2(gap * 0.78, 0) + Vector2(0, height - from.y - randf_range(0, 26)))
		ground.append(Vector2(from.x + gap, height))
		ground.append(Vector2(from.x + gap + half * 2.0, height))
		for i in 3:
			gems.append({"at": Vector2(from.x + gap * (0.3 + 0.2 * i), maxf(136.0 if pads.size() == 1 else 56.0, maxf(hill, 128.0) - 62.0 - 14.0 * (i % 2))), "seed": randf(), "gone": false})
		pads.append({"x": from.x + gap + half, "y": height, "half": half, "gold": is_gold, "done": false})

func _ground_y(x: float) -> float:
	for i in range(ground.size() - 1, 0, -1):
		if x >= ground[i - 1].x:
			return lerpf(ground[i - 1].y, ground[i].y, clampf(inverse_lerp(ground[i - 1].x, ground[i].x, x), 0.0, 1.0))
	return ground[0].y

func play(delta: float) -> void:
	_follow(delta)
	_run_fires(delta)
	if rest > 0.0:
		rest -= delta
		if rest <= 0.0:
			speed = Vector2(50, -120)
		return
	_fly(delta)
	for shown in gems:
		if shown.at.distance_to(ship_at) < 30.0:
			shown.gone = true
			take_gem(shown.at)
	gems = gems.filter(func(shown): return not shown.gone and shown.at.x > view_x - 60)
	_touch_ground()
	_add_ahead()

func _fly(delta: float) -> void:
	var wanted := keys.x * 0.62 if uses_keys else clampf((aim().x - ship_at.x) / 130.0, -1.0, 1.0) * 0.75
	lean = lerpf(lean, wanted, minf(1.0, delta * 9.0))
	burning = holding or keys.y < 0.0
	if burning:
		speed += Vector2.UP.rotated(lean) * THRUST * delta
		if randf() < 0.6:
			sparks(ship_at + Vector2(0, 26).rotated(lean), 1, ICE, 26)
	speed.y += GRAVITY * (1.0 + level * 0.12) * delta
	speed.x *= pow(0.6, delta)
	speed = speed.limit_length(320.0)
	ship_at += speed * delta
	if ship_at.y < TOP:
		ship_at.y = TOP
		speed.y = maxf(speed.y, 0.0)
	ship_at.x = maxf(ship_at.x, last_x - 170.0)

func _touch_ground() -> void:
	var y := _ground_y(ship_at.x)
	if ship_at.y + FEET < y:
		return
	ship_at.y = y - FEET
	for pad in pads:
		if absf(ship_at.x - pad.x) > pad.half:
			continue
		if speed.y > SOFT or absf(speed.x) > 110.0 or absf(lean) > 0.5:
			break
		if pad.done:
			speed = Vector2(speed.x * 0.5, 0.0)
			return
		_land(pad)
		return
	if safe_for <= 0.0:
		mistake(ship_at)
		sparks(ship_at, 34, FLAME, 56)
		sound("blast", 1.2, -8.0)
	speed = Vector2(clampf(-speed.x * 0.4, -90, 90), -190.0)

func _land(pad: Dictionary) -> void:
	pad.done = true
	last_x = pad.x
	landings += 1
	rest = 0.3
	var is_softest := speed.y < SOFTEST
	speed = Vector2.ZERO
	lean = 0.0
	ring(ship_at + Vector2(0, FEET), 70, Color(GOLD if pad.gold else LIGHT_TEAL, 0.8))
	sparks(ship_at + Vector2(0, FEET), 24, ICE, 50)
	sound("upgrade", 1.3 + 0.05 * mini(landings, 8), -8.0)
	if is_softest:
		bonus(8 if pad.gold else 5, "Feather landing", ship_at)
	else:
		reward(6 if pad.gold else 3, ship_at)

func _run_fires(delta: float) -> void:
	next_fire -= delta
	if next_fire <= 0.0:
		next_fire = by_level([4.2, 3.2, 2.5, 1.9])
		var from := Vector2(view_x + size.x + 40, randf_range(40, 170))
		fires.append({"at": from, "speed": Vector2(-randf_range(120, 170), randf_range(-8, 26)), "seed": randf(), "gone": false})
	for moving in fires:
		moving.at += moving.speed * delta
		moving.gone = moving.at.x < view_x - 60
		if safe_for <= 0.0 and rest <= 0.0 and moving.at.distance_to(ship_at) < 34.0:
			moving.gone = true
			sparks(ship_at, 30, FLAME, 50)
			speed += moving.speed.normalized() * 130.0
			mistake(ship_at)
	fires = fires.filter(func(moving): return not moving.gone)

func _follow(delta: float) -> void:
	view_x = lerpf(view_x, ship_at.x - lerpf(start_x, size.x * 0.36, minf(1.0, played)) + speed.x * 0.2, minf(1.0, delta * 5.0))

func on_good_finish() -> void:
	celebrate(ship_at)

func result_words() -> String:
	return score_words(Issue.count_of(landings, "landing"), "crash", "crashes")

func result_place() -> Vector2:
	var place := to_screen(ship_at) + Vector2(0, 70)
	return place if place.y < size.y - 50 else place - Vector2(0, 150)

func paint() -> void:
	_paint_ground()
	for shown in gems:
		gem(shown.at, shown.seed)
	for shown in fires:
		fire(shown.at, shown.speed.angle(), shown.seed)
	_paint_ship()
	paint_effects()
	paint_bonus(ship_at)
	if phase == Phase.READY:
		hint(Vector2(minf(ship_at.x - 30, size.x - HINT_WIDTH), 52), [[true, "Hold to fly"], [false, "Mouse to lean"]])

func _paint_ground() -> void:
	var line := PackedVector2Array()
	for point in ground:
		line.append(to_screen(point))
	for i in line.size() - 1:
		if line[i + 1].x < -10 or line[i].x > size.x + 10:
			continue
		var shape := PackedVector2Array([line[i], line[i + 1], Vector2(line[i + 1].x, size.y + 4), Vector2(line[i].x, size.y + 4)])
		_canvas.draw_colored_polygon(shape, NAVY)
		_canvas.draw_line(line[i] + Vector2(0, 16), line[i + 1] + Vector2(0, 16), Color("173a78"), 1.0)
		_canvas.draw_line(line[i], line[i + 1], Color("0a4ca0"), 5.0)
		_canvas.draw_line(line[i], line[i + 1], EDGE, 2.0)
	_paint_craters()
	var is_next := true
	for pad in pads:
		var middle := to_screen(Vector2(pad.x, pad.y))
		var color: Color = GOLD if pad.gold else TEAL
		if pad.done:
			color = Color("394c62")
		else:
			glow(Vector2(pad.x, pad.y), 62, color, 0.4)
		_canvas.draw_rect(Rect2((middle - Vector2(pad.half, 3)).round(), Vector2(pad.half * 2.0, 6)), color)
		if not pad.done and is_next:
			is_next = false
			for i in 3:
				var y := middle.y - 18 - fposmod(i * 14 - clock * 34.0, 42.0)
				_canvas.draw_polyline([Vector2(middle.x - 7, y - 5), Vector2(middle.x, y), Vector2(middle.x + 7, y - 5)], Color(color, 0.8), 2.0)
			if middle.x > size.x - 20:
				_canvas.draw_polyline([Vector2(size.x - 20, 180), Vector2(size.x - 12, 187), Vector2(size.x - 20, 194)], color, 2.0)

func _paint_craters() -> void:
	var first := int(view_x / CRATER_GAP) - 1
	for i in range(first, first + int(size.x / CRATER_GAP) + 3):
		var x := i * CRATER_GAP + 23.0 * sin(i * 5.3)
		var radius := 7.0 + 4.0 * sin(i * 2.7)
		var middle := to_screen(Vector2(x, _ground_y(x) + 42.0 + 12.0 * sin(i * 3.9)))
		_canvas.draw_circle(middle, radius, Color("081334"))
		_canvas.draw_arc(middle, radius, 0.3, PI - 0.3, 16, Color("235aa6"), 1.0)

func _paint_ship() -> void:
	var is_fast := speed.y > SOFT and _ground_y(ship_at.x) - ship_at.y < 130.0
	glow(ship_at, 46, RED if is_fast or hurt_for > 0.0 else TEAL, 0.4)
	if burning and phase == Phase.PLAYING and rest <= 0.0:
		var tail := to_screen(ship_at + Vector2(0, 20).rotated(lean))
		var length := 20.0 + 7.0 * sin(clock * 50.0)
		_canvas.draw_line(tail, tail + Vector2(0, length).rotated(lean), EDGE, 9.0)
		_canvas.draw_line(tail, tail + Vector2(0, length * 0.75).rotated(lean), Color.WHITE, 4.0)
	sprite(SHIP, Rect2(0, 0, 64, 71), ship_at, lean, Color(1, 1, 1, 0.75 if safe_for > 0.0 else 1.0), 0.8)
	if safe_for > 0.0:
		dashed_circle(ship_at, 38)
	if is_fast and phase == Phase.PLAYING:
		words("Slow", to_screen(ship_at + Vector2(40, 4)), Color("ff9a8c"))
