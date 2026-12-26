## Barrels that move together. The ones left when its time is up fall at the ship.
class_name Formation extends RefCounted

const SIDE: float = 18.0
const TOP: float = -121.0

var title: String = ""
var most_time: float = 12.0
var barrels: Array[Barrel] = []
var width: float
var level: int
var time: float = 0.0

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
		barrel.let_go(Vector2(randf_range(-20, 20), randf_range(90, 150)))
	barrels.clear()

func is_over() -> bool:
	return barrels.is_empty()

func add(kind: Barrel.Kind, at: Vector2) -> Barrel:
	var barrel := Barrel.new(kind, at)
	barrels.append(barrel)
	return barrel

func build() -> void: pass
func move(_delta: float, _ship: Vector2) -> void: pass
