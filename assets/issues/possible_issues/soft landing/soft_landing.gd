extends MovingGame

const SHIP := preload("res://assets/issues/possible_issues/tempest/assets/spaceship-Sheet.png")
const ENGINE := preload("res://assets/audio/FX/engine running.ogg")
const GRAVITY: float = 165.0
const THRUST: float = 430.0
const SIDE_THRUST: float = 460.0
const SIDE_JETS: float = 150.0
const TOP_SPEED: float = 250.0
const LEAN: float = 0.62
const LAUNCH: float = 185.0
const SOFT: float = 135.0
const SOFTEST: float = 75.0
const CUSHION_FROM: float = 64.0
const CENTER: float = 7.0
const LEAVES_TRAIL_EVERY: float = 0.018
const FEET: float = 26.0
const TOP: float = 26.0

var ship_at: Vector2
var speed: Vector2
var lean: float = 0.0
var start_x: float = 0.0
var rest: float = 0.0
var ground := PackedVector2Array()
var snow := SnowyGround.new()
var pads: Array[Dictionary] = []
var gems: Array[Dictionary] = []
var fires: Array[Dictionary] = []
var next_fire: float = 5.0
var landings: int = 0
var last_x: float = 0.0
var burning: bool = false
var throttle: float = 0.0
var landed_on: Dictionary = {}
var streak: int = 0
var gems_in_row: int = 0
var squash: float = 0.0
var squash_speed: float = 0.0
var kick: float = 0.0
var trail: Array[Dictionary] = []
var next_puff: float = 0.0

var _engine := AudioStreamPlayer.new()

func _ready() -> void:
	super()
	var hum: AudioStreamOggVorbis = ENGINE.duplicate()
	hum.loop = true
	_engine.stream = hum
	_engine.bus = &"Sound FX"
	add_child(_engine)

func setup() -> void:
	bonus_top = 60.0
	start_x = maxf(size.x * 0.36, 206.0)
	ship_at = Vector2(start_x, 300.0 - FEET)
	ground = [Vector2(-900, 300), Vector2(ship_at.x - 150, 316), Vector2(ship_at.x - 40, 300), Vector2(ship_at.x + 40, 300)]
	pads = [{"x": ship_at.x, "y": 300.0, "half": 34.0, "gold": false, "done": true}]
	last_x = ship_at.x
	view_x = 0.0
	_add_ahead()

## The ship waits on its pad until the first press.
func on_start() -> void:
	if not holding:
		landed_on = pads[0]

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
	return SnowyGround.height_at(ground, x)

func play(delta: float) -> void:
	_follow(delta)
	_run_fires(delta)
	_set_throttle(delta)
	if rest > 0.0:
		rest -= delta
	elif not landed_on.is_empty():
		if holding or keys.y < 0.0:
			_take_off()
	else:
		_fly(delta)
		_touch_ground()
	for shown in gems:
		if shown.at.distance_to(ship_at) < 34.0:
			shown.gone = true
			gems_in_row = mini(gems_in_row + 1, 8)
			take_gem(shown.at)
			sound("upgrade", 1.5 + gems_in_row * 0.1, -16.0)
	gems = gems.filter(func(shown): return not shown.gone and shown.at.x > view_x - 60)
	_add_ahead()

func advance(delta: float) -> void:
	super(delta)
	_spring_back(delta)
	_age_trail(delta)
	if phase != Phase.PLAYING:
		_engine.stop()

## The hull gives on landing and springs back.
func _spring_back(delta: float) -> void:
	squash_speed += (-squash * 420.0 - squash_speed * 17.0) * delta
	squash += squash_speed * delta
	kick = lerpf(kick, 0.0, minf(1.0, delta * 9.0))

func _age_trail(delta: float) -> void:
	for puff in trail:
		puff.age += delta
		puff.at += puff.speed * delta
		puff.speed *= pow(0.12, delta)
	trail = trail.filter(func(puff): return puff.age < puff.life)

func _set_throttle(delta: float) -> void:
	burning = landed_on.is_empty() and rest <= 0.0 and (holding or keys.y < 0.0)
	throttle = move_toward(throttle, 1.0 if burning else 0.0, delta * (9.0 if burning else 6.0))
	if throttle <= 0.0:
		_engine.stop()
		return
	if not _engine.playing:
		_engine.play()
	_engine.volume_db = linear_to_db(throttle * 0.32)
	_engine.pitch_scale = 0.9 + 0.35 * throttle

func _take_off() -> void:
	landed_on = {}
	throttle = 1.0
	speed = Vector2(clampf(aim().x - ship_at.x, -60.0, 60.0), -LAUNCH)
	squash_speed = -5.0
	_blow_snow(16, 1.0)
	sound("launch", 0.7, -12.0)

## The ship eases into the spot over the mouse: it leans toward it, then leans back to brake.
func _fly(delta: float) -> void:
	var gap := keys.x * 160.0 if uses_keys else aim().x - ship_at.x
	var wanted_speed := clampf(gap * 2.4, -TOP_SPEED, TOP_SPEED)
	var wanted_lean := clampf((wanted_speed - speed.x) / 120.0, -1.0, 1.0) * LEAN
	lean = lerpf(lean, wanted_lean, 1.0 - exp(-13.0 * delta))
	speed.x = move_toward(speed.x, wanted_speed, SIDE_JETS * delta)
	if burning:
		speed.x += sin(lean) * SIDE_THRUST * throttle * delta
		speed.y -= THRUST * lerpf(0.6, 1.0, throttle) * delta
		_leave_trail(delta)
	speed.y += GRAVITY * (1.0 + level * 0.1) * delta
	speed.y = clampf(speed.y, -230.0, 290.0)
	_cushion(delta)
	ship_at += speed * delta
	if ship_at.y < TOP:
		ship_at.y = TOP
		speed.y = maxf(speed.y, 0.0)
	ship_at.x = maxf(ship_at.x, last_x - 170.0)

## Close above a landing spot the ship slows itself down a little.
func _cushion(delta: float) -> void:
	var height := _ground_y(ship_at.x) - ship_at.y - FEET
	if height > CUSHION_FROM or speed.y < SOFTEST or _pad_under().is_empty():
		return
	var help: float = by_level([7.0, 6.0, 4.5, 3.0])
	speed.y = lerpf(speed.y, SOFTEST, 1.0 - exp(-help * delta))

func _pad_under() -> Dictionary:
	for pad in pads:
		if absf(ship_at.x - pad.x) <= pad.half + 6.0:
			return pad
	return {}

func _leave_trail(delta: float) -> void:
	next_puff -= delta
	if next_puff > 0.0:
		return
	next_puff = LEAVES_TRAIL_EVERY
	var back := Vector2.DOWN.rotated(lean)
	trail.append({"at": ship_at + back * 34.0 + Vector2(randf_range(-3, 3), 0), "speed": back * 90.0 + Vector2(randf_range(-22, 22), 0), "age": 0.0, "life": randf_range(0.35, 0.7), "side": randf_range(4, 7)})
	if _ground_y(ship_at.x) - ship_at.y < 92.0:
		_blow_snow(1, 0.6)

func _blow_snow(count: int, strength: float) -> void:
	var feet := Vector2(ship_at.x, _ground_y(ship_at.x) - 3.0)
	for i in count * 2:
		var side := -1.0 if i % 2 == 0 else 1.0
		trail.append({"at": feet + Vector2(side * randf_range(8, 22), 0), "speed": Vector2(side * randf_range(90, 230), -randf_range(10, 70)) * strength, "age": 0.0, "life": randf_range(0.3, 0.65), "side": randf_range(3, 6), "snow": true})

func _touch_ground() -> void:
	var y := _ground_y(ship_at.x)
	if ship_at.y + FEET < y:
		return
	ship_at.y = y - FEET
	var pad := _pad_under()
	if speed.y <= SOFT and not pad.is_empty():
		_land(pad)
		return
	gems_in_row = 0
	if speed.y <= SOFT:
		_skip()
		return
	if safe_for <= 0.0:
		streak = 0
		mistake(ship_at)
		sparks(ship_at, 34, FLAME, 56)
		sound("blast", 1.2, -8.0)
	squash_speed = 9.0
	speed = Vector2(-speed.x * 0.3, -190.0)

## A gentle touch on open snow only makes the ship hop.
func _skip() -> void:
	speed = Vector2(speed.x * 0.7, -95.0)
	squash_speed = 4.0
	_blow_snow(5, 0.6)
	sound("move", 0.7, -12.0)

func _land(pad: Dictionary) -> void:
	var fall := speed.y
	rest = 0.22
	landed_on = pad
	speed = Vector2.ZERO
	lean = 0.0
	throttle = 0.0
	squash_speed = 4.0 + fall / 20.0
	kick = 3.0 + fall / 22.0
	_blow_snow(12, 0.5 + fall / SOFT * 0.6)
	sound("blast", 2.2, -17.0)
	if pad.done:
		return
	pad.done = true
	pad.lit_at = clock
	last_x = pad.x
	landings += 1
	streak += 1
	gems_in_row = 0
	ring(ship_at + Vector2(0, FEET), 70, Color(GOLD if pad.gold else LIGHT_TEAL, 0.8))
	sparks(ship_at + Vector2(0, FEET), 24, ICE, 50)
	sound("upgrade", 1.1 + 0.08 * mini(streak, 8), -7.0)
	if absf(ship_at.x - pad.x) <= CENTER:
		bonus(6 if pad.gold else 3, "Bullseye", ship_at)
	elif fall < SOFTEST:
		bonus(6 if pad.gold else 3, "Feather landing", ship_at)
	else:
		reward(5 if pad.gold else 2, ship_at)

func _run_fires(delta: float) -> void:
	next_fire -= delta
	if next_fire <= 0.0:
		next_fire = by_level([4.2, 3.2, 2.5, 1.9])
		var from := Vector2(view_x + size.x + 40, randf_range(40, 170))
		fires.append({"at": from, "speed": Vector2(-randf_range(120, 170), randf_range(-8, 26)), "seed": randf(), "gone": false})
	for moving in fires:
		moving.at += moving.speed * delta
		moving.gone = moving.at.x < view_x - 60
		if safe_for <= 0.0 and landed_on.is_empty() and moving.at.distance_to(ship_at) < 30.0:
			moving.gone = true
			sparks(ship_at, 30, FLAME, 50)
			speed += moving.speed.normalized() * 130.0
			streak = 0
			mistake(ship_at)
	fires = fires.filter(func(moving): return not moving.gone)

func _follow(delta: float) -> void:
	view_x = lerpf(view_x, ship_at.x - lerpf(start_x, size.x * 0.36, minf(1.0, played)) + speed.x * 0.3, minf(1.0, delta * 4.5))

func nudge() -> Vector2:
	var shaken := super()
	if Calm.is_on:
		return shaken
	return shaken + Vector2(0, roundf(kick)) * _picture.scale.y

func on_good_finish() -> void:
	celebrate(ship_at)

func result_words() -> String:
	return score_words(Issue.count_of(landings, "landing"), "crash", "crashes")

func result_place() -> Vector2:
	var place := to_screen(ship_at) + Vector2(0, 70)
	return place if place.y < size.y - 50 else place - Vector2(0, 150)

func paint() -> void:
	_paint_ground()
	_paint_trail()
	for shown in gems:
		gem(shown.at, shown.seed)
	for shown in fires:
		fire(shown.at, shown.speed.angle(), shown.seed)
	board_ship(ship_at)
	_paint_ship()
	paint_effects()
	paint_bonus(ship_at)
	if phase == Phase.READY:
		hint(Vector2(minf(ship_at.x - 30, size.x - HINT_WIDTH), 52), [[true, "Hold to fly"], [false, "Mouse to steer"]])

func _paint_ground() -> void:
	snow.draw(_canvas, size, view_x, ground)
	var is_next := true
	for pad in pads:
		var middle := to_screen(Vector2(pad.x, pad.y))
		var color: Color = GOLD if pad.gold else TEAL
		if pad.has("lit_at"):
			_paint_flag(middle + Vector2(pad.half - 6, -3), color, minf(1.0, (clock - pad.lit_at) * 5.0))
		elif pad.done:
			color = Color("3a48c0")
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

func _paint_flag(foot: Vector2, color: Color, raised: float) -> void:
	var top := foot.round() - Vector2(0, roundf(26.0 * raised))
	_canvas.draw_rect(Rect2(top, Vector2(2, foot.y - top.y)), Color("dfe9ff"))
	for column in 7:
		var wave := roundf(sin(clock * 7.0 - column * 0.8) * column / 5.0)
		_canvas.draw_rect(Rect2(top + Vector2(2 + column * 2, wave), Vector2(2, 9)), color)

func _paint_trail() -> void:
	for puff in trail:
		var left: float = 1.0 - puff.age / puff.life
		var side := maxf(1.0, roundf(puff.side * left))
		var color: Color = Color("f4fcff") if puff.has("snow") else ICE[clampi(int((1.0 - left) * 3.0), 0, 2)]
		_canvas.draw_rect(Rect2((to_screen(puff.at) - Vector2.ONE * side / 2.0).round(), Vector2(side, side)), Color(color, minf(1.0, left * 1.6)))

## A mark on the ground under the ship: green when you can land like this, red when you are too fast.
func _paint_mark(is_fast: bool) -> void:
	var ground_at := to_screen(Vector2(ship_at.x, _ground_y(ship_at.x))).round()
	var height := ground_at.y - ship_at.y - FEET
	if height < 8.0:
		return
	var half := roundf(lerpf(13.0, 6.0, clampf(height / 200.0, 0.0, 1.0)))
	_canvas.draw_rect(Rect2(ground_at - Vector2(half, 2), Vector2(half * 2.0, 3)), RED if is_fast else TEAL)

func _paint_ship() -> void:
	var is_fast := speed.y > SOFT and _ground_y(ship_at.x) - ship_at.y < 150.0
	if phase == Phase.PLAYING:
		_paint_mark(is_fast)
	glow(ship_at, 46, RED if is_fast or hurt_for > 0.0 else TEAL, 0.4)
	if throttle > 0.0 and phase == Phase.PLAYING:
		_paint_flame()
	var give := clampf(squash, -0.25, 0.3)
	var middle := to_screen(ship_at) + Vector2(0, FEET * give)
	_canvas.draw_set_transform(middle.round(), lean, Vector2(1.0 + give * 0.7, 1.0 - give) * 0.8)
	_canvas.draw_texture_rect_region(SHIP, Rect2(-32, -35, 64, 71), Rect2(0, 0, 64, 71), Color(1, 1, 1, 0.75 if safe_for > 0.0 else 1.0))
	_canvas.draw_set_transform(Vector2.ZERO)
	if safe_for > 0.0:
		dashed_circle(ship_at, 38)

func _paint_flame() -> void:
	var tail := to_screen(ship_at + Vector2(0, 20).rotated(lean))
	var length := (26.0 + 8.0 * sin(clock * 50.0)) * throttle
	glow(ship_at + Vector2(0, 34).rotated(lean), 24, EDGE, 0.7 * throttle)
	for layer in [[1.0, EDGE, 10.0], [0.74, LIGHT_TEAL, 7.0], [0.5, Color.WHITE, 4.0]]:
		_canvas.draw_line(tail, tail + Vector2(0, length * layer[0]).rotated(lean), layer[1], layer[2])
