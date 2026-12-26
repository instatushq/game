## Two Vs that hang still, then shake loose and dive at the ship one by one.
class_name DiveFormation extends Formation

const ORDER: Array[int] = [6, 2, 9, 0, 11, 4, 7, 1, 12, 5, 3, 10, 8]
const BACK_ORDER: Array[int] = [15, 20, 13, 18, 22, 14, 19, 16, 23, 17, 21]
const BACK_RISE: float = 34.0
const GAP := Vector2(34, 13)
const LOWEST: float = -43.0
const ARRIVAL: float = 1.3
const FIRST_DIVE: float = 2.2
const WAITS: Array[float] = [0.46, 0.41, 0.37, 0.34]
const TOP_SPEEDS: Array[float] = [235.0, 255.0, 280.0, 305.0]
const PULL: float = 330.0
const STEERING: float = 190.0
const SPIN: float = 6.0

var homes: Dictionary[Barrel, Vector2] = {}
var dive_times: Dictionary[Barrel, float] = {}

func build() -> void:
	title = "Dive"
	most_time = 18.0
	_add_v(ORDER, LOWEST, Barrel.Kind.GOLD)
	_add_v(BACK_ORDER, LOWEST - BACK_RISE, Barrel.Kind.HARD)

func _add_v(order: Array[int], lowest: float, tip: Barrel.Kind) -> void:
	var middle := order.size() / 2
	var gap := minf(GAP.x, (width - 60.0) / (ORDER.size() - 1))
	for i in order.size():
		var place := absi(i - middle)
		var home := Vector2((i - middle) * gap, lowest - place * GAP.y)
		var barrel := add(tip if place == 0 else _side_kind(place), home + Vector2(0, -130))
		homes[barrel] = home
		dive_times[barrel] = FIRST_DIVE + order[i] * WAITS[level]

func _side_kind(place: int) -> Barrel.Kind:
	if place % 3 == 0: return Barrel.Kind.TNT
	return Barrel.Kind.HARD if place % 3 == 2 else Barrel.Kind.NORMAL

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
		barrel.turn = shake()

func _dive(barrel: Barrel, delta: float, ship: Vector2) -> void:
	barrel.speed.y = minf(TOP_SPEEDS[level], maxf(barrel.speed.y, 40.0) + PULL * delta)
	barrel.speed.x = (barrel.speed.x + signf(ship.x - barrel.at.x) * STEERING * delta) * pow(0.4, delta)
	barrel.at += barrel.speed * delta
	barrel.turn += SPIN * delta
