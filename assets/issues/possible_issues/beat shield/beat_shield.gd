extends MovingGame

enum Kind {BLUE, GOLD, RED}
enum Part {SONG, SIDES, SWEEP, SKIPS, ECHO}

## How hard the song hits on each quarter of a beat, from 0 to 9.
const HITS := "904290128017602250336014900960128010901190169013905180436164302390526042504590414081703090538050705050316063504250617062805311009052705260437043306130606043504240644035906540544061405192821072904270525042704230727061605350433043403060545071506470619078013090418053503350319062504550356032906170344043306050529052428310319051904140435040806350526046904230517052605470543051608470623146"
const PER_SECOND: float = 125.0 / 60.0
const SONG_BEATS: float = 96.0
const BAR: float = 4.0
const WAY: float = TAU / 8.0
const SHIELD: float = 66.0
const FURTHEST: float = 142.0
const LATE: float = 0.24
const RIGHT_ON: float = 0.16
const TICKS: int = 96
const DEPTH: float = 9.0
const STARS: int = 150
const INDIGO := Color("4b5fe0")
const PETALS: float = 8.0
const KEY_TURN: float = 16.0
const MOUSE_TURN: float = 26.0
const PULSE_HALF: float = 17.0
const SATELLITE := preload("res://assets/issues/possible_issues/shared/sprites/satellites.png")
const COLORS := {Kind.BLUE: EDGE, Kind.GOLD: GOLD, Kind.RED: RED}

var center: Vector2
var reach: float = FURTHEST
var beat: float = 0.0
var facing: float = -PI / 2.0
var pulses: Array[Dictionary] = []
var next_bar: float = 0.0
var way: int = 6
var parts: Array = []
var last_notes: Array = []
var streak: int = 0
var longest: int = 0
var blocked: int = 0
var pushed: float = 0.0
var flash: float = 0.0
var travel: float = 0.0
var speed: float = 0.0
var energy: float = 0.5

@onready var game_track: GameTrack = Music.get_node("GameTrack")

func setup() -> void:
	good_round = 2.0
	effects_volume = -9.0
	mistake_cost = by_level([3, 3, 4, 4])
	_place()

func _place() -> void:
	center = Vector2(size.x / 2.0, 200.0)
	reach = minf(FURTHEST, size.x / 2.0 - 12.0)

func idle(delta: float) -> void:
	_place()
	_listen(delta)
	_move_space(delta)
	_turn_shield(delta)

func play(delta: float) -> void:
	_place()
	_listen(delta)
	_move_space(delta)
	_turn_shield(delta)
	pushed = move_toward(pushed, 0.0, delta * 30.0)
	flash = move_toward(flash, 0.0, delta * 5.0)
	game_track.dip = move_toward(game_track.dip, 1.0, delta * 1.6)
	if next_bar == 0.0:
		next_bar = ceilf((beat + _approach()) / 2.0) * 2.0
	while next_bar < beat + _approach() + BAR:
		_add_bar()
	for pulse in pulses:
		_judge(pulse)
	pulses = pulses.filter(func(pulse): return not pulse.done)

## Follows the song itself, so the pulses stay on the beat even after a slow frame.
func _listen(delta: float) -> void:
	beat += delta * PER_SECOND
	if not game_track.playing or game_track.stream != game_track.find(issue.track):
		return
	var heard := game_track.get_playback_position() * PER_SECOND
	var gap := wrapf(heard - beat, -SONG_BEATS / 2.0, SONG_BEATS / 2.0)
	if absf(gap) < 0.6:
		beat += gap * minf(1.0, delta * 5.0)
		return
	beat += gap
	next_bar = 0.0
	for pulse in pulses:
		pulse.lands += gap

## Space drifts forward and back again every 16 beats, with a push on each beat.
## A long streak makes it all stronger.
func _move_space(delta: float) -> void:
	var was := travel
	var part := fposmod(beat, 1.0)
	var push := 0.65 * (1.0 - pow(1.0 - part, 3.0) - part)
	travel = 3.4 * sin(beat * TAU / 16.0) + 0.3 * push
	speed = lerpf(speed, clampf((travel - was) / maxf(delta, 0.001), -4.0, 4.0), minf(1.0, delta * 14.0))
	var calm := 0.62 if hurt_for <= 0.0 else 0.15
	energy = move_toward(energy, minf(1.0, calm + 0.38 * streak / 20.0), delta * (3.0 if hurt_for > 0.0 else 0.8))

func _approach() -> float:
	return by_level([3.25, 3.0, 2.75, 2.6])

func _half() -> float:
	return by_level([0.76, 0.7, 0.64, 0.6])

func _turn_shield(delta: float) -> void:
	if uses_keys:
		if keys != Vector2.ZERO:
			_turn_to(keys.angle(), KEY_TURN * delta)
	elif pointer.distance_to(center) > 8.0:
		_turn_to((pointer - center).angle(), MOUSE_TURN * delta)

func _turn_to(angle: float, most: float) -> void:
	facing = rotate_toward(facing, angle, most)

func _add_bar() -> void:
	if parts.is_empty():
		parts = [Part.SONG, Part.SIDES, Part.SWEEP, Part.SONG, Part.ECHO]
		if level > 0:
			parts.append(Part.SKIPS)
		parts.shuffle()
	var notes: Array = []
	match parts.pop_back():
		Part.SONG: notes = _song_notes()
		Part.SIDES: notes = _side_notes()
		Part.SWEEP: notes = _sweep_notes()
		Part.SKIPS: notes = _skip_notes()
		Part.ECHO: notes = _echo_notes()
	last_notes = notes
	for i in notes.size():
		var kind := Kind.GOLD if i == notes.size() - 1 and randf() < 0.6 else Kind.BLUE
		_add_pulse(next_bar + notes[i][0], notes[i][1] * WAY, kind)
	way = roundi(notes[-1][1])
	_add_reds(notes)
	next_bar += BAR

func _add_pulse(lands: float, angle: float, kind: Kind) -> void:
	pulses.append({"lands": lands, "angle": angle, "kind": kind, "done": false, "let_by": false})

## Picks the moments where the song hits hardest in this bar.
func _song_notes() -> Array:
	var slots := range(8)
	var first := int(fposmod(next_bar, SONG_BEATS)) * 4
	slots.sort_custom(func(a, b): return _hit_at(first + a * 2) > _hit_at(first + b * 2))
	slots = slots.slice(0, by_level([4, 5, 6, 6]))
	slots.sort()
	var notes: Array = []
	var at := way
	for slot in slots:
		at += [-2, -1, 1, 2].pick_random()
		notes.append([slot / 2.0, at])
	return notes

func _side_notes() -> Array:
	var gap: float = by_level([1.0, 1.0, 1.0, 0.75])
	var count := int(BAR / gap)
	var at := way + 2
	var notes: Array = []
	for i in count:
		if i == count / 2:
			at += [-2, 2].pick_random()
		notes.append([i * gap, at + 4 * (i % 2)])
	return notes

func _sweep_notes() -> Array:
	var step: int = [-1, 1].pick_random()
	var turns_back := level > 1 and randf() < 0.6
	var at := float(way)
	var notes: Array = []
	for i in 16:
		if turns_back and i == 8:
			step = -step
		at += step * by_level([0.5, 0.5, 0.5, 0.6])
		if level > 2 or i % 2 == 1:
			notes.append([i / 4.0, at])
	return notes

func _skip_notes() -> Array:
	var at := way
	var notes: Array = []
	for time in [0.0, 0.75, 1.5, 2.0, 2.75, 3.5]:
		at += [-3, -2, 2, 3].pick_random()
		notes.append([time, at])
	return notes

func _echo_notes() -> Array:
	if last_notes.is_empty():
		return _song_notes()
	return last_notes.map(func(note): return [note[0], note[1] + 4])

## A red one follows right where the shield just was, so you have to move away.
func _add_reds(notes: Array) -> void:
	for note in notes:
		if randf() > by_level([0.0, 0.1, 0.15, 0.2]):
			continue
		var lands: float = next_bar + note[0] + 0.5
		var angle: float = note[1] * WAY
		var is_clear := pulses.all(func(pulse): return absf(pulse.lands - lands) > 0.4 or absf(angle_difference(pulse.angle, angle)) > _half() * 2.0 + 0.2)
		if is_clear and notes[-1] != note:
			_add_pulse(lands, angle, Kind.RED)

func _hit_at(place: int) -> int:
	return HITS[posmod(place, HITS.length())].to_int()

func _judge(pulse: Dictionary) -> void:
	var late: float = beat - pulse.lands
	if late < 0.0:
		return
	var off := absf(angle_difference(pulse.angle, facing))
	if pulse.kind == Kind.RED:
		if not pulse.let_by and off < _half() - 0.06 and safe_for <= 0.0:
			pulse.done = true
			_get_hurt(pulse.angle)
		pulse.let_by = true
		pulse.done = pulse.done or late > 0.45
	elif off < _half() + 0.1:
		pulse.done = true
		_block(pulse, off)
	elif late > LATE and not pulse.let_by:
		pulse.let_by = true
	elif late > 0.45:
		pulse.done = true
		if safe_for <= 0.0:
			_get_hurt(pulse.angle, 26.0)

func _block(pulse: Dictionary, off: float) -> void:
	if pulse.let_by:
		return
	var at := center + Vector2.from_angle(pulse.angle) * SHIELD
	blocked += 1
	streak += 1
	longest = maxi(longest, streak)
	pushed = 3.0
	flash = 0.6
	var is_right_on := off < RIGHT_ON
	sparks(at, 8 if is_right_on else 5, [LIGHT_TEAL, TEAL, Color.WHITE], 30 if is_right_on else 22)
	if is_right_on:
		ring(at, 18, Color(LIGHT_TEAL, 0.5))
	sound("smash", 1.5 + 0.02 * mini(streak, 20), -14.0)
	if streak % 10 == 0:
		bonus(3, "%d on the beat" % streak, center + Vector2(24, -96))
	elif pulse.kind == Kind.GOLD:
		sparks(at, 8, [GOLD, Color("ffe2a0")], 50)
		reward(2, at)
	elif streak % 3 == 0:
		reward(1, at)

func _get_hurt(angle: float, distance: float = SHIELD) -> void:
	var at := center + Vector2.from_angle(angle) * distance
	streak = 0
	game_track.dip = 0.55
	explosion(at)
	sparks(at, 14, FLAME, 50)
	mistake(center, 0.7)

func on_finish() -> void:
	game_track.dip = 1.0
	pulses = []

func _exit_tree() -> void:
	game_track.dip = 1.0

func result_words() -> String:
	return score_words("%d blocked" % blocked, "hit")

func result_place() -> Vector2:
	return center + Vector2(0, -116)

func paint() -> void:
	_paint_song()
	_paint_beats()
	var next: float = pulses.reduce(func(soonest, pulse): return minf(soonest, pulse.lands) if pulse.kind != Kind.RED and not pulse.let_by else soonest, INF)
	for pulse in pulses:
		_paint_pulse(pulse, 1.0 if pulse.lands <= next + 0.01 or pulse.kind == Kind.RED else 0.6)
	_paint_satellite()
	_paint_shield()
	paint_effects()
	if phase == Phase.READY:
		_canvas.draw_set_transform(Vector2.ZERO)
		hint(Vector2(center.x - 62, 296), [[false, "Move to turn"], [true, "Click to start"]])

func paint_sky() -> void:
	_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	DrawnSky.draw_dust(_canvas, size, Vector2(sin(clock * 0.15) * 30.0, 0))
	_paint_stars()
	_paint_petals()
	_clear_timer()

## Keeps the countdown readable.
func _clear_timer() -> void:
	for i in 4:
		_canvas.draw_rect(Rect2(size.x / 2.0 - 30 + i * 3, 6 + i, 60 - i * 6, 22 - i * 2), Color(0, 0, 0, 0.4))

func _paint_stars() -> void:
	for i in STARS:
		var depth := fposmod(i * 0.618034 * DEPTH + travel * 0.9, DEPTH)
		var angle := fposmod(sin(i * 12.9898) * 43758.5453, TAU) + _twist(depth)
		var radius := 26.0 * pow(1.38, depth)
		var tail := radius * pow(1.38, -clampf(speed * 0.16, -0.7, 0.7))
		var shown := clampf((radius - 40.0) / 160.0, 0.0, 1.0) * minf(1.0, (DEPTH - depth) * 2.0)
		var color := Color(LIGHT_TEAL if i % 5 == 0 else Color("8fc4ff"), 0.75 * shown)
		var ray := Vector2.from_angle(angle)
		_canvas.draw_line(center + ray * tail, center + ray * (radius + 1.5), color, 1.0 if radius < 170.0 else 2.0)

func _twist(depth: float) -> float:
	return sin(beat * TAU / 32.0) * 0.5 + depth * 0.07

## Petals that open and close, each ring turned half a petal from the next.
func _paint_petals() -> void:
	var kick := _strength_at(beat * 4.0)
	for number in range(ceili(travel - DEPTH), floori(travel) + 1):
		var depth := travel - number
		var shown := minf(1.0, depth * 1.4) * minf(1.0, (DEPTH - depth) / 2.0) * energy
		var color: Color = [LIGHT_TEAL, EDGE, INDIGO][posmod(number, 3)]
		var bend := (0.09 + 0.17 * kick * energy) * (1.0 if posmod(number, 2) == 0 else -1.0)
		var points := PackedVector2Array()
		for i in 161:
			var angle := i * TAU / 160.0
			var radius := (reach + 34.0) * pow(1.2, depth) * (1.0 + bend * cos(angle * PETALS))
			points.append(center + Vector2.from_angle(angle + _twist(depth)) * radius)
		_canvas.draw_polyline(points, Color(color, 0.22 * shown), 7.0)
		_canvas.draw_polyline(points, Color(color, 0.85 * shown), 2.0)

## The song runs around the ring as bars.
func _paint_song() -> void:
	var inner := reach + 4.0 + 3.0 * _strength_at(beat * 4.0)
	for i in TICKS:
		var around := fposmod(float(i) / TICKS * PETALS, 1.0)
		var strength := _strength_at(beat * 4.0 - absf(around - 0.5) * 12.0) * energy
		var ray := Vector2.from_angle(PI / 2.0 + i * TAU / TICKS + _twist(0.0))
		var outer := inner + 5.0 + 52.0 * strength
		if ray.y < 0.0 and absf(ray.x) < 0.24:
			outer = minf(outer, (center.y - 30.0) / -ray.y)
		_canvas.draw_line(center + ray * inner, center + ray * outer, Color(EDGE, 0.4 + 0.5 * strength), 2.0)
		if strength > 0.15:
			_canvas.draw_line(center + ray * (outer - 3.0 - 10.0 * strength), center + ray * outer, Color(TEAL.lerp(LIGHT_TEAL, strength), 0.9), 2.0)

## Each hit fades over the next beat.
func _strength_at(place: float) -> float:
	var strongest := 0.0
	for back in 4:
		var age := back + fposmod(place, 1.0)
		strongest = maxf(strongest, _hit_at(floori(place) - back) / 9.0 * (1.0 - age / 4.0))
	return strongest

func _paint_beats() -> void:
	var gap := (reach - SHIELD) / _approach()
	for i in ceili(_approach()):
		var radius := SHIELD + (i + 1.0 - fposmod(beat, 1.0)) * gap
		if radius < reach:
			dashed_circle(center, radius, Color(EDGE, 0.4 * (reach - radius) / (reach - SHIELD) + 0.08))
	_canvas.draw_arc(center, SHIELD, 0, TAU, 64, Color(EDGE, 0.75 - 0.35 * fposmod(beat, 1.0)), 1.0)

func _paint_pulse(pulse: Dictionary, strength: float) -> void:
	var to_go: float = (pulse.lands - beat) / _approach()
	if to_go > 1.0:
		return
	var radius: float = SHIELD + to_go * (reach - SHIELD)
	if to_go < 0.0:
		radius = SHIELD + (pulse.lands - beat) * 88.0
	var shown := strength * minf(1.0, (1.0 - to_go) * 6.0)
	if pulse.kind == Kind.RED:
		_paint_mine(center + Vector2.from_angle(pulse.angle) * radius, shown * clampf(1.0 + to_go * 8.0, 0.0, 1.0))
		return
	var color: Color = COLORS[pulse.kind]
	glow(center + Vector2.from_angle(pulse.angle) * (radius + 6), 46, color, 0.55 * shown)
	for i in range(4, 0, -1):
		var behind := radius + 3.0 + i * 5.0
		if behind < reach + 8:
			_paint_arc(behind, pulse.angle, PULSE_HALF * (1.0 - i * 0.09), Color(color, shown * (0.5 - i * 0.1)), 2.0)
	_paint_arc(radius + 1.0, pulse.angle, PULSE_HALF, Color(color, shown), 5.0)
	_paint_arc(radius, pulse.angle, PULSE_HALF - 2.0, Color(color.lightened(0.75), shown), 2.0)

func _paint_arc(radius: float, angle: float, half: float, color: Color, width: float) -> void:
	var wide := half / maxf(radius, 12.0)
	_canvas.draw_arc(center, radius, angle - wide, angle + wide, 12, color, width)

func _paint_mine(at: Vector2, shown: float) -> void:
	glow(at, 46, RED, 0.5 * shown)
	for i in 8:
		var ray := Vector2.from_angle(clock * 2.0 + i * TAU / 8.0)
		_canvas.draw_line(at + ray * 6.0, at + ray * 12.0, Color(RED, shown), 3.0)
	_canvas.draw_circle(at, 8.0, Color(RED, shown))
	_canvas.draw_circle(at, 5.0, Color(Color("5a1023"), shown))

func _paint_satellite() -> void:
	var hurt := hurt_for / 0.35
	glow(center, 90, RED.lerp(TEAL, 1.0 - hurt), 0.22 + 0.12 * (1.0 - fposmod(beat, 1.0)))
	var frame := int(clock * 6.0) % 8
	sprite(SATELLITE, Rect2(frame * 112, 9 * 72, 112, 72), center, 0.0, Color(1, 1.0 - 0.5 * hurt, 1.0 - 0.5 * hurt))

func _paint_shield() -> void:
	var half := _half()
	var radius := SHIELD - pushed
	glow(center + Vector2.from_angle(facing) * radius, 62, TEAL, 0.4 + 0.3 * flash)
	_canvas.draw_arc(center, radius, facing - half, facing + half, 24, TEAL, 6.0)
	_canvas.draw_arc(center, radius + 1.0, facing - half + 0.03, facing + half - 0.03, 24, LIGHT_TEAL.lerp(Color.WHITE, flash), 2.0)
