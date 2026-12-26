## A V that hangs still, then shakes loose and dives at the ship one by one.
class_name DiveFormation extends Formation

const ORDER: Array[int] = [6, 2, 9, 0, 11, 4, 7, 1, 12, 5, 3, 10, 8]
const GAP := Vector2(34, 13)
const LOWEST: float = -43.0
const ARRIVAL: float = 1.3
const FIRST_DIVE: float = 2.2
const WAITS: Array[float] = [0.55, 0.48, 0.42, 0.36]
const SHAKE_TIME: float = 0.45
const TOP_SPEEDS: Array[float] = [220.0, 240.0, 265.0, 290.0]
const PULL: float = 330.0
const STEERING: float = 150.0
const SPIN: float = 6.0

var homes: Dictionary[Barrel, Vector2] = {}
var dive_times: Dictionary[Barrel, float] = {}

func build() -> void:
	title = "Dive"
	most_time = 14.0
	var middle := ORDER.size() / 2
	var gap := minf(GAP.x, (width - 60.0) / (ORDER.size() - 1))
	for i in ORDER.size():
		var place := absi(i - middle)
		var home := Vector2((i - middle) * gap, LOWEST - place * GAP.y)
		var barrel := add(_kind_at(place), home + Vector2(0, -130))
		homes[barrel] = home
		dive_times[barrel] = FIRST_DIVE + ORDER[i] * WAITS[level]

func _kind_at(place: int) -> Barrel.Kind:
	if place == 0: return Barrel.Kind.GOLD
	return Barrel.Kind.TNT if place % 3 == 0 else Barrel.Kind.NORMAL

func move(delta: float, ship: Vector2) -> void:
	for barrel in barrels:
		if time < dive_times[barrel]:
			_hang(barrel)
		else:
			_dive(barrel, delta, ship)

func _hang(barrel: Barrel) -> void:
	var arrived := 1.0 - pow(1.0 - minf(1.0, time / ARRIVAL), 3)
	barrel.at = homes[barrel] + Vector2(sin(time * 1.6) * 12.0, -130.0 * (1.0 - arrived))
	if dive_times[barrel] - time < SHAKE_TIME:
		barrel.turn = sin(time * 60.0) * 0.12

func _dive(barrel: Barrel, delta: float, ship: Vector2) -> void:
	barrel.speed.y = minf(TOP_SPEEDS[level], maxf(barrel.speed.y, 40.0) + PULL * delta)
	barrel.speed.x = (barrel.speed.x + signf(ship.x - barrel.at.x) * STEERING * delta) * pow(0.4, delta)
	barrel.at += barrel.speed * delta
	barrel.turn += SPIN * delta
