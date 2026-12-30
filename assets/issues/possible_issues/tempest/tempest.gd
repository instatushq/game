extends MiniGame

const SHIP := preload("res://assets/issues/possible_issues/tempest/assets/spaceship-Sheet.png")
const ORANGE_ROCK := preload("res://assets/issues/possible_issues/tempest/assets/asteroid_special_1.png")
const TUNNEL_ROCKS := [
	preload("res://assets/issues/possible_issues/tempest/assets/asteroid_1.png"),
	preload("res://assets/issues/possible_issues/tempest/assets/asteroid_2.png"),
	preload("res://assets/issues/possible_issues/tempest/assets/asteroid_3.png"),
	preload("res://assets/issues/possible_issues/tempest/assets/asteroid_4.png"),
]
const TUNNEL_ROCK_PIECES := preload("res://assets/issues/possible_issues/tempest/assets/asteroid_break.png")
const KEYS := preload("res://assets/HUD/issue controls.png")
const SHOT_SOUND := preload("res://assets/issues/possible_issues/tempest/assets/sfx/sfx_shoot.wav")
const WALLS := preload("res://assets/issues/possible_issues/tempest/walls.gdshader")
const LIGHT := preload("res://assets/issues/possible_issues/tempest/light.gdshader")
const WALL_TILE := preload("res://assets/issues/possible_issues/tempest/assets/wall_tile.png")

const RED_BARREL := preload("res://assets/issues/possible_issues/barrel invader/barrels/tnt/tnt barrels.png")

enum Type { PLAIN, ORANGE, TOUGH, RED }

const LANES: int = 16
const DEEP: int = 13
const NEAR: float = -0.72
const SHIP_DEPTH: float = 0.17
const SHOT_REACH: float = 5.6
const SHOT_SPEED: float = 26.0
const FIRE_EVERY: float = 0.115
const TURNING_FIRE: float = 0.04
const TOUGH_SHOTS: Array[int] = [2, 3, 3, 4]
const RED_WAITS: Array[float] = [3.6, 3.1, 2.7, 2.3]
const RED_REACH: float = 0.4
const ROCKS_PER_POWER: int = 4
const THREE_GUNS: int = 12
const FIVE_GUNS: int = 24
const GATE_TIMES: Array[float] = [15.0, 30.0]
const FAR_AWAY: float = 1000000.0
const WALL_COLUMNS: int = 96
const WALL_ROWS: int = 40
const SHADOW := Color("070918")
const RED := Color("ff4d4f")
const ORANGE := Color("ffb547")
const GOLD := Color("ffb547")
const WORLDS := [
	Color("8fe0cc"),
	Color("9db4ff"),
	Color("e79bff"),
]
const SUN := [
	{"size": 1.25, "color": Color("ffb547")},
	{"size": 0.95, "color": Color("ffd98a")},
	{"size": 0.6, "color": Color("fff6d8")},
]
const WIDEST_SHAFT: float = 216.0
const FIRST_ROCKS: int = 10
const WARNING: String = "Don't shoot red"

var way: float = 0.0
var rush: float = 2.0
var bend: Vector2
var hole: Vector2
var gates: Array[float] = []
var ship_lane: float = 4.0
var target_lane: float = 4.0
var turn_side: float = 1.0
var held_for: float = 0.0
var pressed_lane: float = 4.0
var tap_step: float = 0.0
var locked_rock: Dictionary = {}
var last_pointer: Vector2
var tilt: float = 0.0
var nudge_direction: Vector2
var trail: Array[Dictionary] = []
var rocks: Array[Dictionary] = []
var arriving: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var lights: Array[Dictionary] = []
var next_wave: float = 0.4
var next_red: float = 6.0
var has_met_red: bool = false
var rocks_sent: int = 0
var is_warning: bool = false
var next_shot: float = 0.0
var chain: int = 0
var toward_power: int = 0
var broken: int = 0
var message: String = ""
var message_color: Color
var message_for: float = 0.0

var _shot_player := AudioStreamPlayer.new()
var _walls := Node2D.new()
var _wall_look := ShaderMaterial.new()
var _lights := Node2D.new()
var _light_points := PackedVector2Array()
var _light_colors := PackedColorArray()
var _light_corners := PackedInt32Array()

func _ready() -> void:
	super()
	good_round = 1.0
	broken_rock = TUNNEL_ROCK_PIECES
	_shot_player.stream = SHOT_SOUND
	_shot_player.bus = &"Sound FX"
	_shot_player.volume_db = -24.0
	add_child(_shot_player)
	var space := ColorRect.new()
	space.color = Color.BLACK
	space.size = Vector2(4096, SCREEN_HEIGHT)
	_wall_look.shader = WALLS
	_set_wall("tile", WALL_TILE)
	_walls.material = _wall_look
	_walls.draw.connect(_draw_walls)
	_lights.material = ShaderMaterial.new()
	_lights.material.shader = LIGHT
	_lights.draw.connect(_draw_lights)
	for layer in [space, _walls, _lights]:
		layer.show_behind_parent = true
		_canvas.add_child(layer)

func setup() -> void:
	last_pointer = get_viewport().get_mouse_position() / _picture.scale.x
	bend = _swing_at(way)

func advance(delta: float) -> void:
	super(delta)
	var speed := 2.0
	if phase == Phase.PLAYING:
		speed = _pace()
	elif celebrating():
		speed = _pace() * (1.0 + finished_for * 3.0)
	rush += (speed - rush) * minf(1.0, delta * 4.0)
	way += (rush if phase == Phase.FINISHED else minf(rush, 4.0)) * delta
	bend = _swing_at(way)
	message_for = maxf(0.0, message_for - delta)
	for light in lights:
		light.age += delta
		if not light.missed:
			light.depth += delta * 2.0
	lights = lights.filter(func(light): return light.age < light.life)
	for step in trail:
		step.age += delta
	trail = trail.filter(func(step): return step.age < 0.42)
	_lights.queue_redraw()

func nudge() -> Vector2:
	if Calm.is_on:
		return Vector2.ZERO
	return (nudge_direction * shake * 3.6).round() * _picture.scale.x

func paint_sky() -> void:
	pass

func idle(delta: float) -> void:
	_steer(delta)

func play(delta: float) -> void:
	_steer(delta)
	if gates.size() < GATE_TIMES.size() and played > GATE_TIMES[gates.size()]:
		gates.append(way + DEEP)
	_send_rocks(delta)
	_fire(delta)
	_move_rocks(delta)
	_move_shots(delta)
	rocks = rocks.filter(func(rock_left): return not rock_left.gone)
	shots = shots.filter(func(shot): return not shot.gone)

func on_finish() -> void:
	for left in rocks:
		sparks(_place(left.lane, left.depth), 8, [_tint(left.depth), Color.WHITE], 30)
	rocks.clear()
	arriving.clear()
	shots.clear()

func result_words() -> String:
	return score_words(Issue.count_of(broken, "rock"), "mistake")

func result_place() -> Vector2:
	return _middle() + Vector2(0, 66)

func _pace() -> float:
	return (3.7 + 3.0 * played / duration) * (1.0 + level * 0.13)

func _wrap(lane: float) -> float:
	return fposmod(lane, LANES)

func _between(to: float, from: float) -> float:
	return fposmod(to - from + LANES / 2.0, LANES) - LANES / 2.0

func _lane_toward(direction: Vector2) -> float:
	return _wrap(direction.angle() / TAU * LANES)

func _steer(delta: float) -> void:
	var keys := Vector2(_pressed("move_right") - _pressed("move_left"), _pressed("move_down") - _pressed("move_up"))
	if keys != Vector2.ZERO:
		_steer_with_keys(keys, delta)
	elif held_for > 0.0:
		_settle()
	elif pointer.distance_to(last_pointer) > 0.5:
		locked_rock = {}
		target_lane = _lane_toward((pointer - _middle()) / _radius())
	last_pointer = pointer
	if not locked_rock.is_empty():
		target_lane = locked_rock.lane
		if locked_rock.gone:
			locked_rock = {}
	var step := clampf(_between(target_lane, ship_lane) * (1.0 - exp(-20.0 * delta)), -34.0 * delta, 34.0 * delta)
	ship_lane = _wrap(ship_lane + step)
	next_shot -= absf(step) * TURNING_FIRE
	tilt = lerpf(tilt, clampf(step / maxf(delta, 0.001) * 0.022, -0.5, 0.5), 0.2)
	trail.append({"lane": ship_lane, "age": 0.0})

func _pressed(action: StringName) -> float:
	return 1.0 if Input.is_action_pressed(action) or Input.is_action_just_pressed(action) else 0.0

func _steer_with_keys(keys: Vector2, delta: float) -> void:
	locked_rock = {}
	var away := _between(_lane_toward(keys), target_lane)
	if absf(away) < 7.0 and away != 0.0:
		turn_side = signf(away)
	if held_for == 0.0:
		pressed_lane = target_lane
		tap_step = turn_side * minf(1.0, absf(away))
	held_for += delta
	var speed := 8.0 + 14.0 * minf(1.0, held_for / 0.16)
	target_lane = _wrap(target_lane + turn_side * minf(absf(away), speed * delta))

func _settle() -> void:
	held_for = 0.0
	var is_tap := absf(_between(target_lane, pressed_lane)) < absf(tap_step)
	if is_tap:
		target_lane = _wrap(pressed_lane + tap_step)
	var reach := 0.8 if is_tap else 1.6
	for near in rocks:
		if near.type == Type.RED or near.depth > SHOT_REACH + 2.0 or absf(_between(near.lane, target_lane)) > reach:
			continue
		if locked_rock.is_empty() or near.depth < locked_rock.depth:
			locked_rock = near
	if not is_tap:
		target_lane = floorf(target_lane) + 0.5

func _send_rocks(delta: float) -> void:
	next_wave -= delta
	if next_wave <= 0.0 and played < duration - 2.2:
		var progress := played / duration
		next_wave = _add_wave(progress) * (1.12 - 0.4 * progress) / (1.0 + level * 0.12)
	next_red -= delta
	if next_red <= 0.0 and rocks_sent >= FIRST_ROCKS and played < duration - 2.2:
		next_red = RED_WAITS[level] * randf_range(0.8, 1.2)
		_add_red()
	for coming in arriving:
		if coming.at > played:
			continue
		coming.gone = true
		rocks.append({
			"lane": coming.lane,
			"depth": float(DEEP),
			"type": coming.type,
			"shots_left": TOUGH_SHOTS[level] if coming.type == Type.TOUGH else 1,
			"kind": randi() % 4,
			"turn": randf() * TAU,
			"spin": randf_range(-2.4, 2.4),
			"pace": randf_range(0.94, 1.06),
			"side": [-1.0, 1.0].pick_random(),
			"gone": false,
		})
		if coming.type == Type.RED and not has_met_red:
			has_met_red = true
			_say(WARNING, Color("ff9a8c"), 3.0)
			is_warning = true
	arriving = arriving.filter(func(coming): return not coming.gone)

func _add_wave(progress: float) -> float:
	var lane := randi() % LANES + 0.5
	var side: int = [-1, 1].pick_random()
	if rocks_sent < FIRST_ROCKS:
		_add_rock(lane, 0.0)
		return 0.85
	match randi_range(0, 1 if progress < 0.3 else 5):
		0:
			for i in 4 + int(5.0 * progress):
				_add_rock(lane + i * side, i * (0.22 - 0.08 * progress))
			return 1.8
		1:
			for i in 2 + int(3.0 * progress):
				_add_rock(lane + i, i * 0.3)
				_add_rock(lane - i, i * 0.3 + 0.15)
			return 1.7
		2:
			for i in 4:
				_add_rock(lane + i * 4, i * 0.32)
			return 1.4
		3:
			for i in 3:
				_add_rock(lane + i * 2, i * 0.3, Type.ORANGE)
			return 1.5
		4:
			for i in 3:
				_add_rock(lane + i * 3, i * 0.6, Type.TOUGH)
			return 2.2
	for group in 2:
		for i in 4:
			_add_rock(lane + group * 7 + i, group * 0.7)
	return 1.7

func _add_rock(lane: float, delay: float, type: Type = Type.PLAIN) -> void:
	rocks_sent += 1
	arriving.append({"lane": _wrap(lane), "at": played + delay, "type": type, "gone": false})

## Red barrels keep to an empty lane, so there is always a way to leave them alone.
func _add_red() -> void:
	var lanes := range(LANES).filter(func(lane): return _is_lane_empty(lane + 0.5))
	if lanes.is_empty():
		return
	_add_rock(lanes.pick_random() + 0.5, 0.0, Type.RED)

func _is_lane_empty(lane: float) -> bool:
	return arriving.all(func(coming): return absf(_between(coming.lane, lane)) > 1.0) \
		and rocks.all(func(ahead): return ahead.depth < DEEP - 4.0 or absf(_between(ahead.lane, lane)) > 1.0)

func _guns() -> Array:
	if chain >= FIVE_GUNS:
		return [-1.0, -0.5, 0.0, 0.5, 1.0]
	if chain >= THREE_GUNS:
		return [-0.7, 0.0, 0.7]
	return [0.0]

func _fire(delta: float) -> void:
	next_shot -= delta
	if next_shot > 0.0:
		return
	next_shot = FIRE_EVERY
	for gun in _guns():
		shots.append({"lane": _wrap(ship_lane + gun), "depth": 0.25, "is_middle": gun == 0.0, "gone": false})
	_shot_player.pitch_scale = randf_range(0.95, 1.1)
	_shot_player.play()

func _move_rocks(delta: float) -> void:
	for moving in rocks:
		moving.depth -= _pace() * moving.pace * delta
		moving.turn += moving.spin * delta
		if moving.type == Type.ORANGE:
			moving.lane = _wrap(moving.lane + moving.side * 1.6 * delta)

func _move_shots(delta: float) -> void:
	for shot in shots:
		var from: float = shot.depth
		shot.depth += SHOT_SPEED * delta
		shot.gone = shot.depth > SHOT_REACH
		for target in rocks:
			if target.gone or not _is_in_line(shot, target):
				continue
			if target.depth <= minf(shot.depth, SHOT_REACH) and target.depth >= from - 0.7:
				shot.gone = true
				_shoot(target)
				break
	for target in rocks:
		if not target.gone and target.depth <= 0.0:
			_let_through(target)

## Only the middle gun can set off a red barrel, so extra guns never make steering around one harder.
func _is_in_line(shot: Dictionary, target: Dictionary) -> bool:
	var away := absf(_between(target.lane, shot.lane))
	if target.type == Type.RED:
		return shot.is_middle and away < RED_REACH
	return away < 0.55

func _shoot(target: Dictionary) -> void:
	if target.type == Type.RED:
		_set_off(target)
		return
	target.shots_left -= 1
	if target.shots_left <= 0:
		_break(target)
		return
	sparks(_place(target.lane, target.depth), 4, ICE, 14.0 + 30.0 * _zoom(target.depth))
	sound("move", 1.7, -12.0)

func _set_off(target: Dictionary) -> void:
	target.gone = true
	var at := _place(target.lane, maxf(0.0, target.depth))
	explosion(at, EXPLOSION, 0.6 + _zoom(target.depth) * 1.6)
	sparks(at, 18, FLAME, 60)
	_add_light(target, RED)
	sound("blast", 1.2, -8.0)
	if safe_for > 0.0:
		return
	_drop_guns()
	mistake(at)

func _break(target: Dictionary) -> void:
	target.gone = true
	chain += 1
	broken += 1
	var at := _place(target.lane, target.depth)
	var zoom := _zoom(target.depth)
	var color: Color = ORANGE if target.type == Type.ORANGE else _tint(target.depth)
	_add_light(target, color)
	if target.type == Type.ORANGE:
		explosion(at, EXPLOSION, zoom * 1.5)
	else:
		rock_pieces(at, zoom * 1.5)
	sparks(at, 10, [color, color, Color.WHITE], 20.0 + 60.0 * zoom)
	sound("smash", minf(2.0, 0.9 + chain * 0.02), -9.0)
	toward_power += ROCKS_PER_POWER if target.type == Type.TOUGH else 1
	if toward_power >= ROCKS_PER_POWER:
		toward_power -= ROCKS_PER_POWER
		reward(1, at)
	if chain == THREE_GUNS:
		_say("Three guns", Color("f7f8f8"))
		sound("upgrade", 1.4, -6.0)
	elif chain == FIVE_GUNS:
		_say("Five guns", GOLD)
		sound("upgrade", 1.7, -6.0)

func _let_through(target: Dictionary) -> void:
	if target.type == Type.RED:
		_pass_red(target)
		return
	target.gone = true
	var at := _place(target.lane, 0.0)
	if safe_for > 0.0:
		sparks(at, 10, [LIGHT_TEAL, TEAL, Color.WHITE], 40)
		return
	_drop_guns()
	_add_light(target, RED, true)
	if shake <= 0.0:
		nudge_direction = Vector2.from_angle(target.lane / LANES * TAU)
	mistake(at)
	_signs[-1].at = at.lerp(_middle(), 0.16)
	sparks(at, 14, [RED, Color("ff9a8c"), Color("8195de")], 60)

func _pass_red(target: Dictionary) -> void:
	if absf(_between(target.lane, ship_lane)) < 0.8:
		_set_off(target)
	target.gone = true

func _drop_guns() -> void:
	if chain >= FIVE_GUNS:
		chain = THREE_GUNS
		_say("Three guns left", Color("ff9a8c"))
		return
	if chain >= THREE_GUNS:
		_say("One gun left", Color("ff9a8c"))
	chain = 0

func _add_light(target: Dictionary, color: Color, missed: bool = false) -> void:
	lights.append({"lane": target.lane, "depth": target.depth, "color": color, "missed": missed, "age": 0.0, "life": 0.8 if missed else 0.55})

func _say(text: String, color: Color, time: float = 1.1) -> void:
	message = text
	message_color = color
	message_for = time
	is_warning = false

func _middle() -> Vector2:
	return Vector2(size.x / 2.0, size.y / 2.0 + 8.0)

func _radius() -> Vector2:
	return Vector2(minf(WIDEST_SHAFT, size.x / 2.0 - 48.0), 158.0)

func _swing_at(distance: float) -> Vector2:
	return Vector2(sin(distance * 0.06) * 260.0 + sin(distance * 0.031 + 1.0) * 200.0, cos(distance * 0.05) * 120.0)

func _gate(number: int) -> float:
	return gates[number] if gates.size() > number else FAR_AWAY

func _tilt_at(distance: float) -> float:
	return PI / 2.0 * (1.0 - smoothstep(0.0, 7.0, distance - _gate(0))) - maxf(0.0, distance - _gate(1)) * 0.07

func _zoom(depth: float) -> float:
	return 1.0 / (1.0 + depth * 0.85)

func _world_at(distance: float) -> float:
	var world := 0.0
	for gate in gates:
		world += smoothstep(0.0, 1.5, distance - gate)
	return world

func _tint(depth: float) -> Color:
	var world := _world_at(way + depth)
	var index := mini(int(world), WORLDS.size() - 1)
	return WORLDS[index].lerp(WORLDS[mini(index + 1, WORLDS.size() - 1)], world - index)

func _place(lane: float, depth: float) -> Vector2:
	var angle := lane / LANES * TAU
	var edge := Vector2.from_angle(angle) * _radius()
	var along := Vector2.from_angle(_tilt_at(way + depth))
	var across := Vector2(-along.y, along.x)
	var zoom := _zoom(depth)
	var at := along * edge.dot(along) * (0.06 + 0.94 * zoom)
	at += across * edge.dot(across) * zoom
	if depth > 0.0:
		at += (_swing_at(way + depth) - bend) * zoom * 0.55
	return _middle() + at

func _draw_walls() -> void:
	var points := PackedVector2Array()
	var places := PackedVector2Array()
	var corners_of_panels := PackedInt32Array()
	for row in WALL_ROWS + 1:
		var zoom := lerpf(_zoom(DEEP), _zoom(NEAR), pow(float(row) / WALL_ROWS, 1.7))
		for column in WALL_COLUMNS + 1:
			points.append(Vector2.ZERO)
			places.append(Vector2(float(column) / WALL_COLUMNS * LANES, zoom))
	for row in WALL_ROWS:
		for column in WALL_COLUMNS:
			var first := row * (WALL_COLUMNS + 1) + column
			var below := first + WALL_COLUMNS + 1
			corners_of_panels.append_array([first, first + 1, below + 1, first, below + 1, below])
	var item := _walls.get_canvas_item()
	RenderingServer.canvas_item_set_custom_rect(item, true, Rect2(0, 0, 4096, SCREEN_HEIGHT))
	RenderingServer.canvas_item_add_triangle_array(item, corners_of_panels, points, PackedColorArray([Color.WHITE]), places)

func paint() -> void:
	hole = (_place(0, DEEP) + _place(LANES / 2.0, DEEP)) / 2.0
	_light_walls()
	for shown in _far_to_near(rocks):
		_paint_rock(shown)
	paint_effects()
	if _is_ship_visible():
		_paint_ship()
	_paint_words()

func _light_walls() -> void:
	var waves := PackedVector4Array()
	var wave_colors := PackedVector3Array()
	var misses := PackedVector2Array()
	for light in lights:
		var strength: float = 1.0 - light.age / light.life
		if light.missed:
			misses.append(Vector2(light.lane, strength))
		else:
			waves.append(Vector4(light.lane, light.depth, strength, 0.0))
			wave_colors.append(Vector3(light.color.r, light.color.g, light.color.b))
	waves = waves.slice(-8)
	wave_colors = wave_colors.slice(-8)
	misses = misses.slice(-4)
	waves.resize(8)
	wave_colors.resize(8)
	misses.resize(4)
	_set_wall("middle", _middle())
	_set_wall("radius", _radius())
	_set_wall("bend", bend)
	_set_wall("way", way)
	_set_wall("gates", Vector2(_gate(0), _gate(1)))
	_set_wall("ship_lane", ship_lane)
	_set_wall("ship_light", 0.0 if phase == Phase.FINISHED else 1.0)
	_set_wall("waves", waves)
	_set_wall("wave_colors", wave_colors)
	_set_wall("misses", misses)

func _set_wall(part: StringName, value: Variant) -> void:
	_wall_look.set_shader_parameter(part, value)

func _far_to_near(things: Array[Dictionary]) -> Array[Dictionary]:
	var sorted := things.duplicate()
	sorted.sort_custom(func(one, other): return one.depth > other.depth)
	return sorted

func _draw_lights() -> void:
	_light_points.clear()
	_light_colors.clear()
	_light_corners.clear()
	_light_sun()
	for shown in _far_to_near(rocks):
		_light_rock(shown)
	if _is_ship_visible():
		_light_ship()
	for shot in _far_to_near(shots):
		_light_shot(shot)
	if phase == Phase.READY:
		_shade_hint()
	RenderingServer.canvas_item_add_triangle_array(_lights.get_canvas_item(), _light_corners, _light_points, _light_colors)

func _shape(points: PackedVector2Array, color: Color, strength: float) -> void:
	var first := _light_points.size()
	var shown := Color(color, strength / 2.0)
	_light_points.append_array(points)
	for i in points.size():
		_light_colors.append(shown)
	for i in range(2, points.size()):
		_light_corners.append_array([first, first + i - 1, first + i])

func _bar(from: Vector2, to: Vector2, color: Color, width: float, strength: float = 1.0) -> void:
	var half := maxf(0.72, width / 2.0)
	var angle := (to - from).angle()
	var points := PackedVector2Array()
	for i in 5:
		points.append(to + Vector2.from_angle(angle - PI / 2.0 + i * PI / 4.0) * half)
	for i in 5:
		points.append(from + Vector2.from_angle(angle + PI / 2.0 + i * PI / 4.0) * half)
	_shape(points, color, strength)

func _halo(at: Vector2, radius: float, color: Color, strength: float) -> void:
	var first := _light_points.size()
	_light_points.append(at)
	_light_colors.append(Color(color, strength / 2.0))
	for i in 16:
		_light_points.append(at + Vector2.from_angle(i * TAU / 16.0) * radius)
		_light_colors.append(Color(color, 0.0))
		_light_corners.append_array([first, first + 1 + i, first + 1 + (i + 1) % 16])

func _light_sun() -> void:
	var wide := absf(_place(0, DEEP).x - _place(LANES / 2.0, DEEP).x) / 2.0
	for step in SUN:
		var points := PackedVector2Array()
		for i in 16:
			points.append((hole + Vector2.from_angle(TAU * i / 16.0) * wide * step.size).round())
		_shape(points, step.color, 1.0)

func _rock_zoom(depth: float) -> float:
	return 1.16 * pow(_zoom(maxf(0.0, depth)), 0.72)

func _light_rock(shown: Dictionary) -> void:
	var at := _place(shown.lane, maxf(0.0, shown.depth))
	var reach := 46.0 * _rock_zoom(shown.depth)
	match shown.type:
		Type.ORANGE:
			_halo(at, reach, ORANGE, 1.2)
		Type.RED:
			_halo(at, reach, RED, 1.3)
		_:
			_halo(at, reach, Color("04202e"), 0.7)

func _paint_rock(shown: Dictionary) -> void:
	var at := _place(shown.lane, maxf(0.0, shown.depth))
	var zoom := _rock_zoom(shown.depth)
	var fade := clampf((DEEP - shown.depth) / 1.5, 0.0, 1.0)
	if shown.type == Type.RED:
		sprite(RED_BARREL, Rect2(0, 0, 34, 40), at, shown.turn, Color(1, 1, 1, fade), zoom * 1.15)
		return
	if shown.type == Type.ORANGE:
		var frame := int(clock * 12.0 + shown.kind) % 7
		sprite(ORANGE_ROCK, Rect2(frame * 64, 0, 64, 64), at, 0.0, Color(1, 1, 1, fade), zoom * 1.12)
		return
	if shown.type == Type.TOUGH:
		sprite(TUNNEL_ROCKS[shown.kind], Rect2(0, 0, 64, 64), at, shown.turn, Color(1, 1, 1, fade), zoom * 1.3)
		_paint_shell(shown, at, 34.0 * zoom, fade)
		return
	sprite(TUNNEL_ROCKS[shown.kind], Rect2(0, 0, 64, 64), at, shown.turn, Color(1, 1, 1, fade), zoom)

## One piece of the shell for every shot it still takes.
func _paint_shell(shown: Dictionary, at: Vector2, radius: float, fade: float) -> void:
	var piece := TAU / TOUGH_SHOTS[level]
	for i in shown.shots_left:
		var start: float = shown.turn + i * piece
		_canvas.draw_arc(at.round(), radius, start, start + piece * 0.72, 10, Color(LIGHT_TEAL, fade), 2.0)

func _light_shot(shot: Dictionary) -> void:
	var from := _place(shot.lane, shot.depth)
	var to := _place(shot.lane, shot.depth + 0.7)
	var color := Color("ffb547") if chain >= FIVE_GUNS else Color("36b5f5")
	var zoom := _zoom(shot.depth)
	_bar(from, to, SHADOW, 13.0 * zoom + 3.0)
	_bar(from, to, color, 8.0 * zoom + 1.5)
	_bar(from, to, Color.WHITE, 3.4 * zoom + 0.8)

func _ship_color() -> Color:
	if chain >= FIVE_GUNS:
		return Color("ffb547")
	return Color("25e9b4") if chain >= THREE_GUNS else Color("36b5f5")

func _is_ship_visible() -> bool:
	return phase != Phase.FINISHED or (did_well and finished_for < 1.15)

func _ship_depth() -> float:
	if phase == Phase.FINISHED:
		return pow(clampf(finished_for / 1.1, 0.0, 1.0), 1.6) * 11.0
	return SHIP_DEPTH

func _ship_zoom() -> float:
	if phase == Phase.FINISHED:
		return 0.95 * maxf(0.12, _zoom(_ship_depth()))
	return 0.95

func _light_ship() -> void:
	var color := _ship_color()
	_light_trail(color)
	var at := _place(ship_lane, _ship_depth())
	var zoom := _ship_zoom()
	var back := (at - hole).normalized() * zoom
	var flame := 20.0 + 6.0 * sin(clock * 40.0)
	_halo(at, 40.0 * zoom, Color("04202e"), 0.7)
	_bar(at + back * 12.0, at + back * (13.0 + flame * 0.7), color, 11.0 * zoom)
	_bar(at + back * 12.0, at + back * (13.0 + flame), color.lerp(Color.WHITE, 0.55), 6.0 * zoom)
	_bar(at + back * 12.0, at + back * (13.0 + flame * 0.8), Color.WHITE, 3.0 * zoom)

func _paint_ship() -> void:
	var at := _place(ship_lane, _ship_depth())
	var shooting := phase == Phase.PLAYING and next_shot > FIRE_EVERY * 0.5
	var facing := (hole - at).angle() + PI / 2.0
	if safe_for > 0.0 and phase == Phase.PLAYING:
		var strength := minf(1.0, safe_for * 3.0)
		glow(at, 46, TEAL, 0.35 * strength)
		dashed_circle(at, 38, Color(LIGHT_TEAL, 0.95 * strength))
	sprite(SHIP, Rect2(192 if shooting else 0, 0, 64, 71), at, facing + tilt, Color.WHITE, _ship_zoom())

func _light_trail(color: Color) -> void:
	for band in [[13.0, 0.5, color], [5.0, 1.0, color], [2.0, 1.0, color.lerp(Color.WHITE, 0.6)]]:
		for i in range(1, trail.size()):
			var turned := absf(_between(trail[i].lane, trail[i - 1].lane))
			if turned == 0.0 or turned > 3.0:
				continue
			var strength: float = 1.0 - trail[i].age / 0.42
			_bar(_behind_ship(trail[i - 1]), _behind_ship(trail[i]), band[2], band[0] * strength, band[1] * minf(1.0, strength * 1.6))

func _behind_ship(step: Dictionary) -> Vector2:
	return _middle() + (_place(step.lane, 0.0) - _middle()) * (0.93 + step.age / 0.42 * 0.16)

func _paint_words() -> void:
	if phase == Phase.PLAYING and chain > 4:
		words(str(chain), hole + Vector2(0, 7), GOLD if chain >= FIVE_GUNS else Color.WHITE, true, 3 if chain >= THREE_GUNS else 2)
	if message_for > 0.0 and phase == Phase.PLAYING:
		words(message, _message_place(), Color(message_color, minf(1.0, message_for * 3.0)), true, 2 if is_warning else 3)
	if phase == Phase.READY:
		_paint_hint()

## The warning about red barrels stays by the ship, where the player is looking.
func _message_place() -> Vector2:
	if not is_warning:
		return Vector2(size.x / 2.0, size.y - 12.0)
	var place := _place(ship_lane, SHIP_DEPTH) - Vector2(0, 44)
	return place.clamp(Vector2(90, 54), size - Vector2(90, 50))

func _hint_place() -> Vector2:
	return Vector2(maxf(8.0, _middle().x - 214.0), _middle().y - 24.0).round()

func _shade_hint() -> void:
	var outside := Rect2(_hint_place() - Vector2(22, 14), Vector2(210, 78))
	var inside := outside.grow_individual(-40, -24, -40, -24)
	var first := _light_points.size()
	for box in [outside, inside]:
		for corner in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			_light_points.append(box.position + box.size * corner)
			_light_colors.append(Color(SHADOW, 0.85 if box == inside else 0.0))
	for i in 4:
		var next := (i + 1) % 4
		for corner in [i, next, next + 4, i, next + 4, i + 4]:
			_light_corners.append(first + corner)
	for corner in [4, 5, 6, 4, 6, 7]:
		_light_corners.append(first + corner)

func _paint_hint() -> void:
	var start := _hint_place()
	_canvas.draw_texture_rect_region(MOUSE, Rect2(start, Vector2(14, 20)), Rect2(0, 0, 14, 20))
	var text_x := 22
	if size.x > 200.0:
		_canvas.draw_texture_rect_region(KEYS, Rect2(start + Vector2(22, 0), Vector2(48, 19)), Rect2(21, 6, 48, 19))
		text_x = 80
	words("Fly around", start + Vector2(text_x, 16), Color.WHITE)
	_canvas.draw_texture_rect_region(MOUSE, Rect2(start + Vector2(0, 30), Vector2(14, 20)), Rect2(14, 0, 14, 20))
	words("or Space to start", start + Vector2(22, 46), Color.WHITE)
