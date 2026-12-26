## Rows that march to the side and step down at each edge, faster as fewer are left.
class_name RowsFormation extends Formation

const PATTERN: Array[String] = ["nnnTnnnTnnn", "hnnnnGnnnnh", "nnTnnnnnTnn"]
const GAP := Vector2(36, 40)
const DROP_SPEED: float = 120.0
const STEP := Vector2(10, 12)
const TILT: float = 0.12
const QUICKEST_STEP: float = 0.16
const FULL_ROWS_WAIT: float = 0.5
const PACES: Array[float] = [1.0, 0.88, 0.76, 0.66]
const FALL_WAITS: Array[float] = [2.4, 2.0, 1.6, 1.3]
const FALL_SPEEDS: Array[float] = [125.0, 140.0, 155.0, 170.0]

signal stepped(step: int)

var direction: int = 1
var step: int = 0
var next_step: float = 0.0
var next_fall: float = 0.0
var full_count: int = 0

func build() -> void:
	title = "Rows"
	most_time = 15.0
	var longest := PATTERN[0].length()
	var columns := clampi(int((width - 60.0) / GAP.x), 5, longest)
	columns -= 1 - columns % 2
	for i in PATTERN.size():
		var row := PATTERN[i].substr((longest - columns) / 2, columns)
		for j in columns:
			add(Barrel.LETTERS[row[j]], Vector2((j - (columns - 1) / 2.0) * GAP.x, TOP - 130.0 + i * GAP.y))
	full_count = barrels.size()
	next_fall = FALL_WAITS[level]

func move(delta: float, ship: Vector2) -> void:
	if time < 130.0 / DROP_SPEED:
		for barrel in barrels:
			barrel.at.y += DROP_SPEED * delta
		return
	_drop_one(delta, ship)
	next_step -= delta
	if next_step > 0.0 or barrels.is_empty():
		return
	next_step = (QUICKEST_STEP + FULL_ROWS_WAIT * barrels.size() / full_count) * PACES[level]
	step += 1
	_march()
	stepped.emit(step)

## Every now and then the barrel nearest to the ship falls out of the rows.
func _drop_one(delta: float, ship: Vector2) -> void:
	next_fall -= delta
	if next_fall > 0.0 or barrels.is_empty():
		return
	next_fall = FALL_WAITS[level]
	var nearest: Barrel = barrels.reduce(func(best, barrel): return barrel if barrel.at.distance_to(ship) < best.at.distance_to(ship) else best)
	nearest.let_go(nearest.at.direction_to(ship) * FALL_SPEEDS[level])

func _march() -> void:
	var edge := width / 2.0 - SIDE
	var is_at_edge := barrels.any(func(barrel): return absf(barrel.at.x + direction * STEP.x) > edge)
	if is_at_edge:
		direction = -direction
	var way := Vector2(0, STEP.y) if is_at_edge else Vector2(direction * STEP.x, 0)
	for barrel in barrels:
		barrel.at += way
		barrel.turn = TILT if step % 2 == 0 else -TILT
