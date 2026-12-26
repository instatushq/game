## Barrels that move together. The ones left when its time is up fall at the ship.
class_name Formation extends RefCounted

const SIDE: float = 18.0
const TOP: float = -121.0
const SHAKE_TIME: float = 0.45
const SHAKE: float = 0.12
const FALL_GAIN: float = 260.0

var title: String = ""
var most_time: float = 12.0
var barrels: Array[Barrel] = []
var width: float
var level: int
var time: float = 0.0
var next_drop: float = 0.0
var loosening: Barrel = null

func _init(view_width: float, difficulty: int) -> void:
	width = view_width
	level = difficulty
	build()

func advance(delta: float, ship: Vector2) -> void:
	time += delta
	barrels = barrels.filter(func(barrel): return not barrel.is_gone and not barrel.is_loose)
	if time < most_time:
		move(delta, ship)
		return
	for barrel in barrels:
		barrel.let_go(Vector2(randf_range(-20, 20), randf_range(110, 170)), FALL_GAIN)
	barrels.clear()

func is_over() -> bool:
	return barrels.is_empty()

func add(kind: Barrel.Kind, at: Vector2) -> Barrel:
	var barrel := Barrel.new(kind, at)
	barrels.append(barrel)
	return barrel

## Every now and then the barrel nearest to the ship shakes loose and falls at it.
func drop_nearest(delta: float, ship: Vector2, wait: float, speed: float) -> void:
	next_drop -= delta
	if next_drop > SHAKE_TIME:
		return
	if loosening == null:
		loosening = _nearest_to(ship)
	if loosening == null or loosening.is_gone:
		loosening = null
		next_drop = wait
		return
	loosening.turn = shake()
	if next_drop <= 0.0:
		loosening.let_go(loosening.at.direction_to(ship) * speed, FALL_GAIN)
		loosening = null
		next_drop = wait

func shake() -> float:
	return sin(time * 60.0) * SHAKE

func _nearest_to(ship: Vector2) -> Barrel:
	var nearest: Barrel = null
	for barrel in barrels:
		if barrel.kind == Barrel.Kind.TNT:
			continue
		if nearest == null or barrel.at.distance_to(ship) < nearest.at.distance_to(ship):
			nearest = barrel
	return nearest

func build() -> void: pass
func move(_delta: float, _ship: Vector2) -> void: pass
