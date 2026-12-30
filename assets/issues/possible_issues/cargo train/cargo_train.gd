extends MovingGame

const BARREL := preload("res://assets/issues/possible_issues/barrel invader/barrels/normal barrel/neutral barrel.png")
const TNT := preload("res://assets/issues/possible_issues/barrel invader/barrels/tnt/tnt barrels.png")
const TURN: float = 7.5
const STEP: float = 4.0
const FIRST: float = 38.0
const SPACING: float = 24.0
const GATE_HALF: float = 46.0
const MARGIN: float = 24.0

var hero_at: Vector2
var heading: float = 0.0
var trail := PackedVector2Array()
var train: int = 0
var delivered: int = 0
var longest: int = 0
var barrels: Array[Dictionary] = []
var bombs: Array[Dictionary] = []
var fires: Array[Dictionary] = []
var unloading: Array[Dictionary] = []
var next_fire: float = 5.0
var gate_right: bool = true
var gate_y: float = 180.0

func setup() -> void:
	good_round = 1.5
	hero_at = Vector2(size.x * 0.3, 120)
	trail = PackedVector2Array([hero_at])
	for i in 6:
		_add_barrel()

func _free_place(gap: float) -> Vector2:
	var place := Vector2.ZERO
	for i in 30:
		place = Vector2(randf_range(70, size.x - 70), randf_range(56, size.y - (120 if phase == Phase.READY else 44)))
		var is_clear := place.distance_to(hero_at) > gap and place.distance_to(_gate()) > 90.0
		is_clear = is_clear and barrels.all(func(barrel): return barrel.at.distance_to(place) > 56.0)
		is_clear = is_clear and bombs.all(func(bomb): return bomb.at.distance_to(place) > 64.0)
		if is_clear:
			break
	return place

func _add_barrel() -> void:
	barrels.append({"at": _free_place(80.0), "seed": randf(), "age": 0.0, "gone": false})

func _gate() -> Vector2:
	return Vector2(size.x - 22.0 if gate_right else 22.0, gate_y)

func play(delta: float) -> void:
	_steer(delta)
	_pick_up(delta)
	_check_line()
	_check_gate()
	_run_fires(delta)
	for moving in unloading:
		moving.wait -= delta
		if moving.wait <= 0.0 and not moving.done:
			moving.done = true
			sparks(moving.at, 8, ICE, 34)
			sound("smash", 1.0 + 0.05 * moving.number, -9.0)
	unloading = unloading.filter(func(moving): return not moving.done)

func _steer(delta: float) -> void:
	var goal := heading
	if uses_keys:
		if keys != Vector2.ZERO:
			goal = keys.angle()
	elif pointer.distance_to(hero_at) > 12.0:
		goal = (pointer - hero_at).angle()
	heading = rotate_toward(heading, goal, TURN * delta)
	var pace: float = by_level([215.0, 232.0, 248.0, 264.0]) + minf(train, 14) * 4.0
	hero_at += Vector2.from_angle(heading) * pace * delta
	hero_at = hero_at.clamp(Vector2(MARGIN, MARGIN + 6), size - Vector2(MARGIN, MARGIN))
	while trail[0].distance_to(hero_at) > STEP:
		trail.insert(0, trail[0].move_toward(hero_at, STEP))
	var length := int((FIRST + SPACING * (train + 2)) / STEP)
	if trail.size() > length:
		trail.resize(length)

func _place(index: int) -> Vector2:
	return trail[mini(int((FIRST + SPACING * index) / STEP), trail.size() - 1)]

func _pick_up(delta: float) -> void:
	for barrel in barrels:
		barrel.age += delta
		if barrel.at.distance_to(hero_at) < 36.0:
			barrel.gone = true
			train += 1
			longest = maxi(longest, train)
			sparks(barrel.at, 10, ICE, 30)
			sound("move", 0.9 + 0.05 * mini(train, 16), -4.0)
	barrels = barrels.filter(func(barrel): return not barrel.gone)
	while barrels.size() < 6:
		_add_barrel()
	var most: int = by_level([2, 3, 4, 5]) if played > 3.0 else 0
	if bombs.size() < most:
		bombs.append({"at": _free_place(150.0), "age": 0.0, "gone": false})
	for bomb in bombs:
		bomb.age += delta
		if bomb.age > 0.8 and bomb.at.distance_to(hero_at) < 34.0 and safe_for <= 0.0:
			bomb.gone = true
			explosion(bomb.at)
			sound("blast", 1.0, -5.0)
			_cut(maxi(0, train - 3))
			mistake(hero_at)
	bombs = bombs.filter(func(bomb): return not bomb.gone)

func _check_line() -> void:
	if safe_for > 0.0:
		return
	for i in range(3, train):
		if _place(i).distance_to(hero_at) < 21.0:
			_cut(i)
			mistake(hero_at)
			return

func _cut(from: int) -> void:
	for i in range(from, train):
		sparks(_place(i), 10, FLAME, 40)
	train = mini(train, from)

func _check_gate() -> void:
	if train == 0 or hero_at.distance_to(_gate()) > GATE_HALF:
		return
	var power := mini(20, int(train * 0.6 + train * train * 0.06) + 1)
	for i in train:
		unloading.append({"at": _place(i), "wait": 0.05 * i, "number": i, "done": false})
	delivered += train
	if train >= 7:
		bonus(power, "%d in one go" % train, hero_at)
	else:
		reward(power, hero_at)
		sound("upgrade", 1.2, -8.0)
	ring(_gate(), 90, Color(LIGHT_TEAL, 0.8))
	train = 0
	gate_right = not gate_right
	gate_y = randf_range(90, size.y - 80)

func _run_fires(delta: float) -> void:
	next_fire -= delta
	if next_fire <= 0.0:
		next_fire = by_level([3.4, 2.6, 2.0, 1.5])
		var from := Vector2(randf_range(60, size.x - 60), -40.0 if randf() < 0.5 else size.y + 40.0)
		if randf() < 0.5:
			from = Vector2(-40.0 if randf() < 0.5 else size.x + 40.0, randf_range(50, size.y - 50))
		var goal := hero_at if train < 3 else _place(randi() % train)
		fires.append({"at": from, "speed": (goal - from).normalized() * by_level([125.0, 145.0, 165.0, 185.0]), "seed": randf(), "gone": false})
	for moving in fires:
		moving.at += moving.speed * delta
		moving.gone = not Rect2(-70, -70, size.x + 140, size.y + 140).has_point(moving.at)
		if safe_for <= 0.0 and moving.at.distance_to(hero_at) < 32.0:
			moving.gone = true
			sparks(hero_at, 30, FLAME, 50)
			_cut(maxi(0, train - 3))
			mistake(hero_at)
			continue
		for i in train:
			if _place(i).distance_to(moving.at) < 18.0:
				moving.gone = true
				sound("blast", 1.3, -10.0)
				_cut(i)
				break
	fires = fires.filter(func(moving): return not moving.gone)

func on_good_finish() -> void:
	celebrate(hero_at)

func result_words() -> String:
	return score_words(Issue.count_of(delivered, "barrel"), "hit")

func result_place() -> Vector2:
	return below_hero(hero_at)

func paint() -> void:
	_paint_gate()
	for barrel in barrels:
		var zoom := minf(1.0, barrel.age * 5.0) if phase != Phase.READY else 1.0
		glow(barrel.at, 24, EDGE, 0.5)
		sprite(BARREL, Rect2(0, 0, 26, 32), barrel.at + Vector2(0, sin(clock * 2.0 + barrel.seed * 9.0) * 2.0), sin(clock + barrel.seed * 9.0) * 0.2, Color.WHITE, zoom)
	for bomb in bombs:
		glow(bomb.at, 46, RED, 0.5)
		sprite(TNT, Rect2(0, 0, 34, 40), bomb.at, 0.0, Color(1, 1, 1, 0.35 if bomb.age < 0.8 and int(bomb.age * 10) % 2 == 0 else 1.0))
	_paint_train()
	for moving in unloading:
		sprite(BARREL, Rect2(0, 0, 26, 32), moving.at)
	for shown in fires:
		fire(shown.at, shown.speed.angle(), shown.seed)
	_paint_hero()
	paint_effects()
	paint_bonus(hero_at)
	if train > 0 and phase == Phase.PLAYING:
		words(str(train), hero_at + Vector2(30, -26), LIGHT_TEAL)
	if phase == Phase.READY:
		low_hint([[false, "Fly to barrels"], [false, "Tow to the gate"]])

func _paint_gate() -> void:
	var at := _gate()
	var is_ready := train > 0
	var side := 1.0 if gate_right else -1.0
	glow(at, 90, TEAL, 0.6 if is_ready else 0.25)
	for up in [-1.0, 1.0]:
		var top: float = at.y + up * GATE_HALF
		_canvas.draw_rect(Rect2(at.x - 26, top - 4, 52, 8), Color("8b93d9"))
		_canvas.draw_rect(Rect2(at.x - 26, top - 4, 52, 2), Color("cbdbfc"))
		_canvas.draw_rect(Rect2(at.x - side * 26 - 3, top - 7, 6, 14), TEAL if is_ready else Color("394c62"))
	for i in 3:
		var x := at.x + side * (fposmod(clock * 34.0 + i * 14.0, 42.0) - 26.0)
		_canvas.draw_polyline([Vector2(x - side * 5, at.y - 8), Vector2(x, at.y), Vector2(x - side * 5, at.y + 8)], Color(TEAL, 0.9 if is_ready else 0.35), 2.0)

func _paint_train() -> void:
	if train == 0:
		return
	var line := PackedVector2Array([hero_at])
	for i in train:
		line.append(_place(i))
	_canvas.draw_polyline(line, Color(TEAL, 0.7), 2.0)
	for i in range(train - 1, -1, -1):
		var ahead := _place(i - 1) if i > 0 else hero_at
		sprite(BARREL, Rect2(0, 0, 26, 32), _place(i), (ahead - _place(i)).angle() + PI / 2.0, Color.WHITE, 0.85)

func _paint_hero() -> void:
	if celebrating():
		glow(hero_at, 90, TEAL, 0.45)
		hero_move("win", hero_at)
		return
	var left := cos(heading) < -0.05
	var tilt := sin(heading) * 0.35 * (-1.0 if left else 1.0)
	glow(hero_at, 46, RED if hurt_for > 0.0 else TEAL, 0.35)
	if phase == Phase.READY:
		hero("idle", int(clock * 6.0) % 7, hero_at)
	else:
		if randf() < 0.4:
			sparks(hero_at - Vector2.from_angle(heading) * 20.0, 1, ICE, 14)
		hero_move("hit" if hurt_for > 0.0 else "pull", hero_at, tilt, left)
	if safe_for > 0.0:
		dashed_circle(hero_at, 42)
