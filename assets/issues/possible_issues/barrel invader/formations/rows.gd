## Rows that glide from side to side and sink a little at each turn, faster as fewer are left.
class_name RowsFormation extends Formation

const PATTERN: Array[String] = ["hnnTnnhnnTnnh", "nnhnGnnnGnhnn", "nTnnhnnnhnnTn", "hnnhnnTnnhnnh", "nhnnnhnhnnnhn"]
const GAP := Vector2(36, 32)
const ENTRY: float = 190.0
const ENTRY_TIME: float = 1.4
const SINK: float = 13.0
const TURN_TIME: float = 0.7
const SLOWEST: Array[float] = [22.0, 26.0, 31.0, 36.0]
const FASTEST: Array[float] = [62.0, 72.0, 84.0, 96.0]
const SPEED_GAIN: float = 16.0
const ROCK_LENGTH: float = 10.0
const ROCK: float = 0.1
const DROP_WAITS: Array[float] = [1.8, 1.5, 1.3, 1.15]
const DROP_SPEEDS: Array[float] = [140.0, 150.0, 160.0, 172.0]

signal stepped(step: int)

var direction: float = 1.0
var heading: float = 0.0
var speed: float = 0.0
var travelled: float = 0.0
var entered: float = 0.0
var full_count: int = 0

func build() -> void:
	title = "Rows"
	most_time = 17.0
	var longest := PATTERN[0].length()
	var columns := clampi(int((width - 60.0) / GAP.x), 5, longest)
	columns -= 1 - columns % 2
	for i in PATTERN.size():
		var row := PATTERN[i].substr((longest - columns) / 2, columns)
		for j in columns:
			add(Barrel.LETTERS[row[j]], Vector2((j - (columns - 1) / 2.0) * GAP.x, TOP - ENTRY + i * GAP.y))
	full_count = barrels.size()
	speed = SLOWEST[level]
	next_drop = DROP_WAITS[level]

func move(delta: float, ship: Vector2) -> void:
	var way := _entry_way() + _glide_way(delta)
	var rock := sin(travelled / ROCK_LENGTH * PI) * ROCK
	for barrel in barrels:
		barrel.at += way
		barrel.turn = rock
	if time > ENTRY_TIME:
		drop_nearest(delta, ship, DROP_WAITS[level], DROP_SPEEDS[level])

func _entry_way() -> Vector2:
	var before := entered
	entered = ENTRY * (1.0 - pow(1.0 - minf(1.0, time / ENTRY_TIME), 2))
	return Vector2(0, entered - before)

func _glide_way(delta: float) -> Vector2:
	var wanted := lerpf(FASTEST[level], SLOWEST[level], float(barrels.size()) / full_count)
	speed = move_toward(speed, wanted, SPEED_GAIN * delta)
	if _is_near_edge():
		direction = -direction
	heading = move_toward(heading, direction, 2.0 * delta / TURN_TIME)
	var is_turning := heading != direction and time > ENTRY_TIME
	var sink := 2.0 * SINK / TURN_TIME * (1.0 - absf(heading)) if is_turning else 0.0
	_count_steps(absf(heading) * speed * delta)
	return Vector2(heading * speed, sink) * delta

## Leaves room to slow down, so the rows never pass the edge while they turn.
func _is_near_edge() -> bool:
	var edge := width / 2.0 - SIDE - speed * TURN_TIME / 4.0
	return barrels.any(func(barrel): return barrel.at.x * direction > edge)

func _count_steps(way: float) -> void:
	var before := int(travelled / ROCK_LENGTH)
	travelled += way
	var step := int(travelled / ROCK_LENGTH)
	if step != before:
		stepped.emit(step)
