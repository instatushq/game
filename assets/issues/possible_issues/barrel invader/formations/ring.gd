## Rings of barrels turning around a TNT barrel as they come down.
class_name RingFormation extends Formation

const RADIUS: float = 43.0
const COUNT: int = 10
const SIDES: Array[float] = [-1.0, 1.0, 0.0, -1.0]
const EASY_COUNT: int = 3
const SPREAD: float = 0.18
const LEAST_SPREAD: float = 58.0
const WIDTH_FOR_ALL: float = 500.0
const WAITS: Array[float] = [0.0, 1.6, 5.2, 7.2]
const TURN_SPEEDS: Array[float] = [1.45, 1.6, 1.8, 2.0]
const SWAY: float = 30.0
const SPEEDS: Array[float] = [17.0, 19.0, 21.0, 23.0]
const START_Y: float = -210.0
const ARRIVED_Y: float = -88.0
const ARRIVAL: float = 1.1
const DROP_WAITS: Array[float] = [1.7, 1.45, 1.25, 1.1]
const DROP_SPEEDS: Array[float] = [140.0, 150.0, 160.0, 172.0]

var rings: Array[Dictionary] = []

func build() -> void:
	title = "The ring"
	most_time = 16.0
	next_drop = ARRIVAL + DROP_WAITS[level]
	var count := EASY_COUNT if level == DifficultyOrganizer.DIFFICULTY.EASY else SIDES.size()
	for i in count:
		if SIDES[i] == 0.0 and width < WIDTH_FOR_ALL:
			continue
		var direction := 1 if i % 2 == 0 else -1
		var middle := Vector2(SIDES[i] * maxf(LEAST_SPREAD, width * SPREAD), START_Y)
		var ring := {"middle": middle, "direction": direction, "wait": WAITS[i], "barrels": []}
		ring.center = add(Barrel.Kind.TNT, middle)
		for j in COUNT:
			ring.barrels.append(add(Barrel.Kind.HARD if j % 3 == 1 else Barrel.Kind.NORMAL, middle))
		rings.append(ring)

func move(delta: float, ship: Vector2) -> void:
	for ring in rings:
		var middle := Vector2(ring.middle.x + sin(time * 0.9) * SWAY, _height(time - ring.wait))
		ring.center.at = middle
		for i in COUNT:
			var barrel: Barrel = ring.barrels[i]
			if barrel.is_loose:
				continue
			var angle: float = TAU * i / COUNT + time * TURN_SPEEDS[level] * ring.direction
			barrel.at = middle + Vector2.from_angle(angle) * RADIUS
	drop_nearest(delta, ship, DROP_WAITS[level], DROP_SPEEDS[level])

func _height(ring_time: float) -> float:
	var arrived := 1.0 - pow(1.0 - clampf(ring_time / ARRIVAL, 0.0, 1.0), 3)
	return lerpf(START_Y, ARRIVED_Y, arrived) + maxf(0.0, ring_time) * SPEEDS[level]
