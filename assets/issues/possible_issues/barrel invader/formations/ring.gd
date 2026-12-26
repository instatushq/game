## Rings of barrels turning around a TNT barrel as they come down.
class_name RingFormation extends Formation

const RADIUS: float = 43.0
const COUNT: int = 10
const SPREAD: float = 0.18
const LEAST_SPREAD: float = 58.0
const WIDTH_FOR_ALL: float = 500.0
const WAITS: Array[float] = [0.0, 1.6, 5.2, 7.2]
const TURN_SPEEDS: Array[float] = [1.45, 1.6, 1.8, 2.0]
const SWAY: float = 30.0
const SPEEDS: Array[float] = [17.0, 19.0, 21.0, 23.0]
const START_Y: float = -210.0
const ARRIVED_Y: float = -88.0
const ARRIVAL: float = 0.9
const DROP_WAITS: Array[float] = [1.7, 1.45, 1.25, 1.1]
const DROP_SPEEDS: Array[float] = [140.0, 150.0, 160.0, 172.0]

var rings: Array[Dictionary] = []
var sides: Array[float] = []

func build() -> void:
	title = "The ring"
	most_time = 16.0
	next_drop = ARRIVAL + DROP_WAITS[level]
	sides.assign([-1.0, 1.0, 0.0] if width >= WIDTH_FOR_ALL else [-1.0, 1.0])
	for i in WAITS.size():
		if sides.size() < 3 and i == WAITS.size() - 1:
			break
		var middle := Vector2(0, START_Y)
		var ring := {"side": 0.0, "direction": 1 if i % 2 == 0 else -1, "wait": WAITS[i], "start": INF, "is_finished": false, "barrels": []}
		ring.center = add(Barrel.Kind.TNT, middle)
		for j in COUNT:
			ring.barrels.append(add(Barrel.Kind.HARD if j % 3 == 1 else Barrel.Kind.NORMAL, middle))
		rings.append(ring)

func move(delta: float, ship: Vector2) -> void:
	_send_rings()
	for ring in rings:
		if ring.start == INF:
			continue
		var x: float = ring.side * maxf(LEAST_SPREAD, width * SPREAD) + sin(time * 0.9) * SWAY
		var middle := Vector2(x, _height(time - ring.start))
		ring.center.at = middle
		for i in COUNT:
			var barrel: Barrel = ring.barrels[i]
			if barrel.is_loose:
				continue
			var angle: float = TAU * i / COUNT + time * TURN_SPEEDS[level] * ring.direction
			barrel.at = middle + Vector2.from_angle(angle) * RADIUS
	drop_nearest(delta, ship, DROP_WAITS[level], DROP_SPEEDS[level])

## A ring comes when its time is up, or at once in place of a ring that was just finished.
func _send_rings() -> void:
	for ring in rings:
		if ring.start == INF or ring.is_finished or not _is_cleared(ring):
			continue
		ring.is_finished = true
		_send_next(ring.side)
	for ring in rings:
		if ring.start == INF and time >= ring.wait:
			_send(ring, _emptiest_side())

func _send_next(side: float) -> void:
	for ring in rings:
		if ring.start == INF:
			_send(ring, side)
			return

func _send(ring: Dictionary, side: float) -> void:
	ring.start = time
	ring.side = side

func _is_cleared(ring: Dictionary) -> bool:
	return ring.barrels.all(func(barrel): return barrel.is_gone or barrel.is_loose)

func _emptiest_side() -> float:
	var emptiest := sides[0]
	var most_room := -INF
	for side in sides:
		var room := INF
		for ring in rings:
			if ring.start != INF and ring.side == side and not ring.is_finished:
				room = minf(room, time - ring.start)
		if room > most_room:
			most_room = room
			emptiest = side
	return emptiest

func _height(ring_time: float) -> float:
	var arrived := 1.0 - pow(1.0 - clampf(ring_time / ARRIVAL, 0.0, 1.0), 3)
	return lerpf(START_Y, ARRIVED_Y, arrived) + maxf(0.0, ring_time) * SPEEDS[level]
