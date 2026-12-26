## The plates a planet splits into, worked out once for a planet one unit wide.
class_name PlanetPlates extends RefCounted

const DARK := Color("0a2b6e")
const LIT := Color("1a57ad")
const DEEP := Color("04102e")
const WARM_CORE := Color("7cf0d0")
const HOT_CORE := Color("dffcf3")
const NEAR_EDGE := Color("4f9be8")
const FAR_EDGE := Color("061a4a")
const LIGHT_FROM := Vector2(-0.7, -0.7)
const LIT_AT := Vector2(-0.14, -0.14)
const LIT_SIZE: float = 0.82
const RIM: float = 0.985
const APART: float = 0.5
const ROUGHNESS: float = 0.045
const DRIFT: float = 3.2

var _plates: Array[Dictionary] = []

func _init(seed_value: float) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = int(seed_value * 100000.0)
	var middles := _scatter(dice)
	var wave := dice.randf() * TAU
	var lit := _circle(LIT_AT, LIT_SIZE)
	for middle in middles:
		var cell := _cell_of(middle, middles)
		var shape := _roughen(cell, wave)
		if not _can_be_drawn(shape):
			shape = cell
		var bright := Geometry2D.intersect_polygons(shape, lit).filter(_can_be_drawn)
		_plates.append({
			"middle": middle,
			"shape": shape,
			"lit": PackedVector2Array() if bright.is_empty() else bright[0],
			"from": dice.randf_range(0.0, 0.4),
		})

func paint(canvas: Node2D, at: Vector2, radius: float, cracked: float, rim: Color) -> void:
	canvas.draw_circle(at, radius * 0.97, DARK.lerp(DEEP, minf(1.0, cracked * 5.0)))
	canvas.draw_circle(at, radius * 0.9, DARK.lerp(MiniGame.TEAL, minf(1.0, cracked * 2.0)))
	canvas.draw_circle(at, radius * (0.2 + 0.5 * cracked), DARK.lerp(WARM_CORE, minf(1.0, cracked * 4.0)))
	canvas.draw_circle(at, radius * 0.45 * cracked, HOT_CORE)
	for plate in _plates:
		_paint_plate(canvas, plate, at, radius, clampf((cracked - plate.from) / (1.0 - plate.from), 0.0, 1.0), rim)

func _paint_plate(canvas: Node2D, plate: Dictionary, at: Vector2, radius: float, opened: float, rim: Color) -> void:
	var gap := 0.5 * minf(1.0, opened * 6.0) + 0.9 * opened
	var zoom := radius - gap / 0.4
	var middle: Vector2 = plate.middle
	var place := Transform2D(0.0, Vector2(zoom, zoom), 0.0, at + middle * (radius - zoom + opened * DRIFT))
	var shape: PackedVector2Array = place * plate.shape
	canvas.draw_colored_polygon(shape, DARK)
	if not plate.lit.is_empty():
		canvas.draw_colored_polygon(place * plate.lit, LIT)
	for i in shape.size():
		var next := (i + 1) % shape.size()
		var a: Vector2 = plate.shape[i]
		var b: Vector2 = plate.shape[next]
		if a.length() > RIM and b.length() > RIM:
			canvas.draw_line(shape[i], shape[next], rim, 2.0)
		elif opened > 0.0:
			var is_near := (b - a).orthogonal().dot(LIGHT_FROM) < 0.0
			canvas.draw_line(shape[i], shape[next], NEAR_EDGE if is_near else FAR_EDGE, 1.0)

func _can_be_drawn(shape: PackedVector2Array) -> bool:
	return not Geometry2D.triangulate_polygon(shape).is_empty()

func _scatter(dice: RandomNumberGenerator) -> Array[Vector2]:
	var middles: Array[Vector2] = []
	for i in 200:
		var spot := Vector2.from_angle(dice.randf() * TAU) * sqrt(dice.randf()) * 0.92
		if middles.all(func(other): return other.distance_to(spot) > APART):
			middles.append(spot)
	return middles

func _circle(at: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 40:
		points.append(at + Vector2.from_angle(i * TAU / 40.0) * radius)
	return points

## The part of the planet that is closer to this middle than to any other.
func _cell_of(middle: Vector2, middles: Array[Vector2]) -> PackedVector2Array:
	var cell := _circle(Vector2.ZERO, 1.0)
	for other in middles:
		if other == middle:
			continue
		var way := (other - middle).normalized()
		var border := (middle + other) / 2.0
		var aside := way.orthogonal() * 4.0
		var near_side := PackedVector2Array([border - aside, border + aside, border + aside - way * 8.0, border - aside - way * 8.0])
		cell = Geometry2D.intersect_polygons(cell, near_side)[0]
	return cell

## Neighbours bend the same way, so their edges still fit together.
func _roughen(cell: PackedVector2Array, wave: float) -> PackedVector2Array:
	var rough := PackedVector2Array()
	for i in cell.size():
		var next := cell[(i + 1) % cell.size()]
		var parts := maxi(1, int(cell[i].distance_to(next) / 0.12))
		for part in parts:
			var point := cell[i].lerp(next, float(part) / parts)
			var loose := clampf((RIM - point.length()) * 5.0, 0.0, 1.0)
			rough.append(point + Vector2(sin(point.y * 23.0 + wave), sin(point.x * 27.0 + wave * 2.0)) * ROUGHNESS * loose)
	return rough
