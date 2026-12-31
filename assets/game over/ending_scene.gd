class_name EndingScene

## The astronaut keeps the ship up until they no longer can. The sun goes down as they tire.
## The game draws them from sheets made for this scene, one cell for each pose or angle.

signal nose_hit

const SHIP := preload("res://assets/game over/ending_ship.png")
const HOLD := preload("res://assets/game over/ending_hold.png")
const LYING := preload("res://assets/game over/ending_lying.png")
const PLANET := preload("res://assets/game over/ending_planet.png")

const SHIP_CELL := Vector2(220, 195)
const SHIP_ANCHOR := Vector2(115, 115)
const SHIP_COLUMNS: int = 8
const SHIP_ANGLES: int = 40
const FIRST_ANGLE: float = 1.64
const ANGLE_STEP: float = 0.02
const NOSE := Vector2(0, -104)
const WING_TIP := Vector2(80.6, 80.6)

const HOLD_CELL := Vector2(64, 93)
const HOLD_ANCHOR := Vector2(29, 50)
const HOLD_COLUMNS: int = 11
const HOLD_OPEN: int = 0
const HOLD_FOCUS: int = 5
const HOLD_HAPPY: int = 24
const HOLD_HURT: int = 43
const MOST_OPEN_DEPTH: int = 4
const DEEPEST: float = 18.0
const DEPTH_TALL: float = 1.54
const CHEST_TALL: float = 41.0
const SHIP_ON_HANDS: Array[int] = [
	-71, -70, -69, -68, -68, -67, -66, -66, -65, -65, -64, -63, -64, -64, -65, -65, -65, -65, -66
]
const SHIP_BESIDE_HANDS: float = -6.0

const LYING_CELL := Vector2(124, 63)
const LYING_ANCHOR := Vector2(59, 23)
const LYING_COLUMNS: int = 6
const LIE_OPEN: int = 0
const LIE_HURT: int = 1
const DIVE: int = 2
const DIVE_CELLS: int = 8
const WAVE: int = 10
const WAVE_CELLS: int = 4
const LOOK_UP: int = 14
const LOOK_UP_CELLS: int = 3
const PUSH: int = 17
const PUSH_HURT: int = 24
const PUSH_STEPS: int = 6
const LYING_TALL: float = 15.0
const PUSH_TALL: float = 20.0
const LOOK_SHARE: float = 0.45

const GIVE_OUT: float = 2.3
const NOSE_HITS: float = 2.55
const WING_FALLS: float = 2.97
const WING_HITS: float = 3.3
const COUNT_TIME: float = 2.2
const IDLE_TIME: float = 5.2
const LIFT_START: float = 0.06
const LIFT_TIME: float = 0.3
const NOSE_DOWN: float = 2.42
const LEVEL: float = 1.66
const TIRED: float = 1.96
const WING_ON_PACK: float = 33.0
const NOSE_FROM_SUN: float = 106.0

const RADIUS: float = 104.0
const PLANET_HALF := Vector2(116, 116)
const HIGH_SUN: float = 114.0
const LOW_SUN: float = -10.0
const DUSK_SPEED: float = 5.0
const DUSK_TINT := Color(0.9, 0.73, 0.92)
const PIECES := [
	[62, -88, 12, 6], [80, -72, 10, 6], [58, -104, 8, 4], [90, -92, 8, 4], [92, -54, 12, 6], [108, -70, 6, 4], [76, -110, 6, 4]
]
const PIECE := Color("ff9cc8")
const PIECE_SHADE := Color("8a35b8")
const DAY: Array[Color] = [Color("15113f"), Color("281b66"), Color("432788"), Color("7434a0")]
const DUSK: Array[Color] = [Color("0c0b30"), Color("151244"), Color("241a62"), Color("44267f")]
const BANDS: Array[float] = [200.0, 126.0, 66.0]
const BAND_STEP: float = 8.0
const GROUND := Color("08081f")
const GROUND_EDGE := Color("100d30")
const DAY_RIM := Color("ffa3cc")
const DUSK_RIM := Color("8a48b8")
const FAR_RIM := Color("a04a9c")
const RIM := [[190.0, 2.0], [142.0, 2.0], [104.0, 3.0]]
const STAR := Color("8f9cff")
const DIM_STAR := Color("4a4fb0")
const STAR_EVERY: float = 34.0
const STAR_SEED: int = 9
const DUST_TIME: float = 0.55

var wide: float
var ground: float
var sun_x: float
## Where the words are. No star shines there.
var quiet: Rect2
var clock: float = 0.0
var lifting: float = -1.0
var dusk: float = 0.0
var has_landed: bool = false

var _bands: Array[PackedVector3Array] = []
var _stars: PackedVector2Array = []
var _rest: float = _angle_for(WING_ON_PACK)

func lay_out() -> void:
	_bands.clear()
	for band in BANDS.size():
		_bands.append(_runs_of(band))
	_stars.clear()
	var luck := RandomNumberGenerator.new()
	luck.seed = STAR_SEED
	for i in int(wide / STAR_EVERY):
		var at := Vector2((i + luck.randf()) * STAR_EVERY, luck.randf() * (ground - 170.0)).floor()
		if not quiet.has_point(at):
			_stars.append(at)

## Each run is its left side, its top and its width.
func _runs_of(band: int) -> PackedVector3Array:
	var runs := PackedVector3Array()
	var x := 0.0
	while x < wide:
		var wave := 1.6 * sin(x * 0.011 + band * 2.1) + 1.3 * sin(x * 0.027 + band * 5.3) + 0.5
		var top := ground - BANDS[band] + 4.0 * roundf(wave)
		if not runs.is_empty() and runs[-1].y == top:
			runs[-1].z += BAND_STEP
		else:
			runs.append(Vector3(x, top, BAND_STEP))
		x += BAND_STEP
	return runs

func advance(delta: float, wants_lift: bool) -> void:
	if lifting >= 0.0:
		lifting += delta
		if not wants_lift and lifting > LIFT_START + LIFT_TIME:
			lifting = -1.0
			clock = GIVE_OUT
	elif wants_lift and clock < GIVE_OUT:
		lifting = LIFT_START + LIFT_TIME
		has_landed = true
	elif wants_lift and clock >= WING_HITS:
		lifting = 0.0
	else:
		var was_up := clock < NOSE_HITS
		clock += delta
		if was_up and clock >= NOSE_HITS:
			nose_hit.emit()
	has_landed = has_landed or clock >= NOSE_HITS
	dusk = lerpf(dusk, _dusk_now(), 1.0 - exp(-delta * DUSK_SPEED * 3.0))

func skip() -> void:
	if clock < NOSE_HITS and lifting < 0.0:
		clock = NOSE_HITS
		has_landed = true
		nose_hit.emit()

## A still picture of the end, for people who asked for less motion.
func rest() -> void:
	clock = WING_HITS + IDLE_TIME - 0.5
	has_landed = true
	dusk = _dusk_now()

func seconds_so_far(total: int) -> int:
	if has_landed:
		return total
	var share := 1.0 - pow(1.0 - clampf(clock / COUNT_TIME, 0.0, 1.0), 1.7)
	return clampi(int(total * share), 0, maxi(total - 1, 0))

func since_wing_hit() -> float:
	return clock - WING_HITS if lifting < 0.0 else -1.0

func nudge() -> float:
	for hit in [[NOSE_HITS, 3.0], [WING_HITS, 5.0], [WING_HITS + 3.87, 3.0]]:
		var since: float = clock - hit[0]
		if lifting < 0.0 and since >= 0.0 and since < 0.2:
			var way := 1.0 if int(since * 20.0) % 2 == 0 else -1.0
			return roundf(hit[1] * (1.0 - since / 0.2)) * way
	return 0.0

func paint(ink: PixelInk, bottom: float) -> void:
	var rim := DAY_RIM.lerp(DUSK_RIM, dusk)
	_paint_sky(ink)
	_paint_planet(ink)
	_paint_ground(ink, bottom, rim)
	if lifting >= 0.0:
		_paint_lift(ink)
	elif clock < GIVE_OUT:
		_paint_holding(ink)
	elif clock < WING_HITS:
		_paint_fall(ink, rim)
	else:
		_paint_idle(ink, rim)

static func ease_out(share: float) -> float:
	return 1.0 - pow(1.0 - clampf(share, 0.0, 1.0), 3.0)

## Two hard jerks down, a brave push back up, a short stop, and then nothing left.
func _depth_now() -> float:
	if clock < 1.3:
		return 2.5 * clock / 1.3 + 0.9 * absf(sin(clock * 8.0))
	var since := clock - 1.3
	if since < 0.3:
		return 2.5 + 7.5 * ease_out(since / 0.1)
	if since < 0.6:
		return 10.0 + 8.0 * ease_out((since - 0.3) / 0.1)
	if since < 0.92:
		return 18.0 - 8.0 * ease_out((since - 0.6) / 0.14)
	return 10.0 + 8.0 * pow(clampf((since - 0.92) / 0.08, 0.0, 1.0), 2.0)

func _idle_time() -> float:
	return fmod(clock - WING_HITS, IDLE_TIME)

## How far they have pushed the wing up, from 0 to 1.
func _push_now() -> float:
	var now := _idle_time()
	if clock < WING_HITS or now < 2.7 or now >= 3.87:
		return 0.0
	if now < 3.75:
		return 0.4 * ease_out((now - 2.7) / 0.1) + 0.6 * ease_out((now - 2.95) / 0.15)
	return 1.0 - pow((now - 3.75) / 0.12, 2.0)

func _wave_now() -> float:
	var now := _idle_time()
	if now < 0.8 or now >= 2.0:
		return 0.0
	return ease_out((now - 0.8) / 0.15) * minf(1.0, (2.0 - now) / 0.12) * (1.0 + 0.22 * sin(clock * 17.0))

func _dusk_now() -> float:
	if lifting >= 0.0:
		return 0.0
	if clock < GIVE_OUT:
		return 0.3 * _depth_now() / DEEPEST
	return 0.3 + 0.7 * ease_out((clock - GIVE_OUT) / 1.5) - 0.3 * _push_now()

static func _snapped_angle(angle: float) -> float:
	return FIRST_ANGLE + roundf((angle - FIRST_ANGLE) / ANGLE_STEP) * ANGLE_STEP

## The angle that leaves the wing tip this high when the nose is on the ground.
static func _angle_for(tip_height: float) -> float:
	var across := NOSE - WING_TIP
	return atan2(-across.x, -across.y) + acos(-tip_height / across.length())

func _ship_on_nose(angle: float) -> Vector2:
	return Vector2(sun_x + NOSE_FROM_SUN, ground) - NOSE.rotated(_snapped_angle(angle))

func _astronaut_x() -> float:
	return roundf(_ship_on_nose(_rest).x + WING_TIP.rotated(_rest).x - 13.0)

func _paint_cell(ink: PixelInk, sheet: Texture2D, index: int, cell: Vector2, columns: int, corner: Vector2) -> void:
	var part := Rect2(Vector2(index % columns, index / columns) * cell, cell)
	ink.paper.draw_texture_rect_region(sheet, Rect2(corner.round() * ink.unit, cell * ink.unit), part)

func _paint_ship(ink: PixelInk, at: Vector2, angle: float) -> void:
	var index := clampi(roundi((angle - FIRST_ANGLE) / ANGLE_STEP), 0, SHIP_ANGLES - 1)
	_paint_cell(ink, SHIP, index, SHIP_CELL, SHIP_COLUMNS, at.round() - SHIP_ANCHOR)

func _paint_lying(ink: PixelInk, index: int, at: Vector2) -> void:
	_paint_cell(ink, LYING, index, LYING_CELL, LYING_COLUMNS, at.round() - LYING_ANCHOR)

func _paint_astronaut(ink: PixelInk, first_cell: int, depth: int, x: float) -> void:
	var at := Vector2(x, _chest_at(depth)).round()
	_paint_cell(ink, HOLD, first_cell + depth, HOLD_CELL, HOLD_COLUMNS, at - HOLD_ANCHOR)

func _chest_at(depth: int) -> float:
	return ground - CHEST_TALL + depth * DEPTH_TALL

func _ship_on_hands(x: float, depth: int) -> Vector2:
	return Vector2(x + SHIP_BESIDE_HANDS, _chest_at(depth) + SHIP_ON_HANDS[depth])

func _paint_holding(ink: PixelInk) -> void:
	var depth := clampi(roundi(_depth_now()), 0, int(DEEPEST))
	var shiver := roundf(sin(clock * 70.0) * 1.3) if clock > 1.3 else 0.0
	var face := HOLD_OPEN if depth <= MOST_OPEN_DEPTH else HOLD_FOCUS
	_paint_astronaut(ink, face, depth, sun_x + shiver)
	_paint_ship(ink, _ship_on_hands(sun_x + shiver, depth), lerpf(LEVEL, TIRED, depth / DEEPEST))

func _paint_fall(ink: PixelInk, rim: Color) -> void:
	_paint_dust(ink, sun_x + 46.0, clock - NOSE_HITS, rim)
	_paint_jump(ink)
	if clock < NOSE_HITS:
		var share := (clock - GIVE_OUT) / (NOSE_HITS - GIVE_OUT)
		var from := _ship_on_hands(sun_x, int(DEEPEST))
		var until := _ship_on_nose(NOSE_DOWN)
		var at := Vector2(lerpf(from.x, until.x, share), lerpf(from.y, until.y, share * share))
		_paint_ship(ink, at, lerpf(TIRED, NOSE_DOWN, share))
		return
	var angle := _tipping_angle()
	_paint_ship(ink, _ship_on_nose(angle), angle)

## The ship stands on its nose for a moment before the wing comes down.
func _tipping_angle() -> float:
	var since := clock - NOSE_HITS
	var wobble := 0.035 * sin(since * 26.0) * maxf(0.0, 1.0 - since / 0.4)
	var share := 0.0
	if clock >= WING_FALLS:
		share = 0.1 * minf(1.0, (clock - WING_FALLS) / 0.18)
		share += 0.9 * pow(clampf((clock - WING_FALLS - 0.18) / 0.15, 0.0, 1.0), 2.0)
	return lerpf(NOSE_DOWN, _rest, share) + wobble

func _paint_jump(ink: PixelInk) -> void:
	var since := clock - GIVE_OUT
	if since < 0.05:
		_paint_astronaut(ink, HOLD_HURT - int(DEEPEST), int(DEEPEST), sun_x)
		return
	var share := clampf(since / 0.3, 0.0, 1.0)
	var x := lerpf(sun_x, _astronaut_x(), ease_out(share * 0.8) / ease_out(0.8))
	var y := ground - LYING_TALL - 16.0 * sin(share * PI)
	if share < 1.0:
		_paint_lying(ink, DIVE + int(share * DIVE_CELLS), Vector2(x, y))
		return
	var look := ease_out((clock - NOSE_HITS - 0.1) / 0.15) if clock > NOSE_HITS + 0.1 and clock < WING_HITS - 0.06 else 0.0
	var step := roundi(look * LOOK_UP_CELLS)
	var cell := LOOK_UP + step - 1 if step > 0 else LIE_OPEN
	_paint_lying(ink, cell, Vector2(x, y - PUSH_TALL * LOOK_SHARE * step / LOOK_UP_CELLS))

func _paint_idle(ink: PixelInk, rim: Color) -> void:
	var since := clock - WING_HITS
	var push := _push_now()
	var step := roundi(push * PUSH_STEPS)
	var bounce := 5.0 * absf(sin(since * 14.0)) * maxf(0.0, 1.0 - since / 0.3)
	var shiver := sin(clock * 80.0) * 1.8 if push > 0.9 else 0.0
	_paint_dust(ink, _astronaut_x() + 33.0, since, rim)
	_paint_lying(ink, _idle_cell(step), Vector2(_astronaut_x(), ground - LYING_TALL - PUSH_TALL * step / PUSH_STEPS))
	var angle := _angle_for(WING_ON_PACK + PUSH_TALL * push + bounce + shiver)
	_paint_ship(ink, _ship_on_nose(angle), angle)

func _idle_cell(push_step: int) -> int:
	var now := _idle_time()
	if push_step > 0:
		return PUSH + push_step if now < 3.75 else PUSH_HURT + push_step - 1
	var wave := _wave_now()
	if wave > 0.5:
		return WAVE + clampi(roundi((wave - 0.6) / 0.2), 0, WAVE_CELLS - 1)
	var is_dizzy := (now < 0.8 and clock < WING_HITS + IDLE_TIME) or (now >= 3.75 and now < 4.3)
	return LIE_HURT if is_dizzy else LIE_OPEN

func _paint_lift(ink: PixelInk) -> void:
	var resting := _ship_on_nose(_rest)
	if lifting < LIFT_START:
		_paint_lying(ink, LIE_OPEN, Vector2(_astronaut_x(), ground - LYING_TALL))
		_paint_ship(ink, resting, _rest)
		return
	var share := clampf((lifting - LIFT_START) / LIFT_TIME, 0.0, 1.0)
	var up := ease_out(share)
	var spring := 3.5 * sin(clampf((lifting - 0.34) / 0.2, 0.0, 1.0) * PI)
	var breath := 0.9 * absf(sin(lifting * 8.0)) if share >= 1.0 else 0.0
	var depth := clampi(roundi(lerpf(DEEPEST, 2.5, up) - spring + breath), 0, int(DEEPEST))
	var x := lerpf(_astronaut_x(), sun_x, ease_out(share * 1.1))
	var at := _ship_on_hands(x, depth)
	at.x = lerpf(resting.x, at.x, minf(1.0, share * 2.2))
	_paint_astronaut(ink, HOLD_HAPPY, depth, x)
	_paint_ship(ink, at, lerpf(_rest, lerpf(LEVEL, TIRED, depth / DEEPEST), minf(1.0, share * 2.2)))

func _paint_sky(ink: PixelInk) -> void:
	ink.block(Vector2.ZERO, Vector2(wide, ground), DAY[0].lerp(DUSK[0], dusk))
	for band in _bands.size():
		var color := DAY[band + 1].lerp(DUSK[band + 1], dusk)
		for run in _bands[band]:
			ink.block(Vector2(run.x, run.y), Vector2(run.z, ground - run.y), color)
	for i in _stars.size():
		var is_bright := sin(clock * 2.0 + i * 2.0) > -0.6
		ink.block(_stars[i], Vector2(2, 2), STAR if is_bright else DIM_STAR)

func _paint_planet(ink: PixelInk) -> void:
	var middle := Vector2(sun_x, snappedf(ground - lerpf(HIGH_SUN, LOW_SUN, dusk), 2.0))
	var tint := Color.WHITE.lerp(DUSK_TINT, dusk)
	ink.paper.draw_texture_rect(PLANET, Rect2((middle - PLANET_HALF) * ink.unit, PLANET_HALF * 2.0 * ink.unit), false, tint)
	for i in PIECES.size():
		var piece: Array = PIECES[i]
		var size := Vector2(piece[2], piece[3])
		var at := middle + Vector2(piece[0], piece[1] + snappedf(2.5 * sin(clock * 1.3 + i * 1.9), 2.0))
		ink.block(at, size, PIECE_SHADE * tint)
		ink.block(at, size - Vector2(2, 2), PIECE * tint)

func _paint_ground(ink: PixelInk, bottom: float, rim: Color) -> void:
	ink.block(Vector2(0, ground), Vector2(wide, bottom - ground), GROUND)
	ink.block(Vector2(0, ground), Vector2(wide, 5), GROUND_EDGE)
	for i in RIM.size():
		var reach: float = RIM[i][0]
		var left := maxf(0.0, sun_x - reach)
		ink.block(Vector2(left, ground), Vector2(minf(wide, sun_x + reach) - left, RIM[i][1]), rim if i > 0 else FAR_RIM)

func _paint_dust(ink: PixelInk, x: float, since: float, rim: Color) -> void:
	var share := since / DUST_TIME
	if share <= 0.0 or share >= 1.0:
		return
	for way in [-1.0, 1.0]:
		for i in 5:
			var grown := clampf(share * 1.5 - i * 0.08, 0.0, 1.0)
			var size := floorf((9.0 - 7.0 * share) * (1.0 - i * 0.12) / 2.0) * 2.0
			var at := Vector2(x + way * (70.0 + 40.0 * ease_out(grown) - i * 16.0), ground - size - 6.0 * sin(grown * PI) * (1.0 + i * 0.4))
			if grown > 0.0 and size > 0.0:
				ink.block((at / 2.0).round() * 2.0, Vector2(size, size), rim)
