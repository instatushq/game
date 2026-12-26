## Two rings of barrels turning around a TNT barrel as they come down.
class_name RingFormation extends Formation

const RADIUS: float = 43.0
const COUNT: int = 9
const TURN_SPEED: float = 1.25
const SWAY: float = 24.0
const SPEEDS: Array[float] = [14.0, 17.0, 20.0, 23.0]
const START_Y: float = -210.0
const ARRIVED_Y: float = -88.0
const ARRIVAL: float = 1.1
const SECOND_RING_WAIT: float = 1.6

var rings: Array[Dictionary] = []

func build() -> void:
	title = "The ring"
	most_time = 11.0
	for side in 2:
		var direction := 1 if side == 0 else -1
		var middle := Vector2(-direction * width * 0.18, START_Y)
		var ring := {"middle": middle, "direction": direction, "wait": side * SECOND_RING_WAIT, "barrels": []}
		ring.center = add(Barrel.Kind.TNT, middle)
		for i in COUNT:
			ring.barrels.append(add(Barrel.Kind.HARD if i % 4 == 2 else Barrel.Kind.NORMAL, middle))
		rings.append(ring)

func move(_delta: float, _ship: Vector2) -> void:
	for ring in rings:
		var middle := Vector2(ring.middle.x + sin(time * 0.7) * SWAY * ring.direction, _height(time - ring.wait))
		ring.center.at = middle
		for i in COUNT:
			var angle: float = TAU * i / COUNT + time * TURN_SPEED * ring.direction
			ring.barrels[i].at = middle + Vector2.from_angle(angle) * RADIUS

func _height(ring_time: float) -> float:
	var arrived := 1.0 - pow(1.0 - clampf(ring_time / ARRIVAL, 0.0, 1.0), 3)
	return lerpf(START_Y, ARRIVED_Y, arrived) + maxf(0.0, ring_time) * SPEEDS[level]
