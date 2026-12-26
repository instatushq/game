## The huge barrel at the end of a round. Its glowing bolt takes the most damage.
class_name BigBarrel extends Node2D

const PICTURE := preload("res://assets/issues/possible_issues/barrel invader/barrels/big barrel.png")
const GLOW := preload("res://assets/issues/possible_issues/shared/sprites/glow_90.png")
const BOLT_GLOW := preload("res://assets/HUD/glows/glow_24.png")
const SIZE := Vector2(92, 112)
const HALF := Vector2(42, 48)
const BOLTS: Array[Vector2] = [Vector2(-25, 4), Vector2(0, 18), Vector2(25, 4)]
const BOLT_REACH: float = 11.0
const BOLT_TIME: float = 2.2
const BOLT_DAMAGE: int = 3
const BLAST_DAMAGE: int = 10
const BLAST_REACH: float = 74.0
const POWERS: Array[int] = [145, 152, 160, 170]
const STAGES: int = 3
const REST_Y: float = -65.0
const START_Y: float = -225.0
const SWING: float = 130.0
const SWING_SPEED: float = 0.9
const DROP_WAITS: Array[float] = [1.75, 1.6, 1.45, 1.35]
const DROPS := [["T", "n", "h"], ["n", "T", "n"]]
const EXTRA_DROP: String = "h"
const EMPTY := Color("070918")
const SHUT := Color("091e4d")
const LIT := Color("ffb547")
const SHINE := Color("ffe2a0")
const WHITE := Color("f7f8f8")
const BLUE := Color("36b5f5")
const POWER_BLOCKS: int = 15

signal dropped(kinds: Array, at: Vector2)
signal cracked
signal broke

var level: int = 0
var width: float = 553.0
var full_power: int = 1
var power: int = 1
var time: float = 0.0
var next_drop: float = 0.0
var drops: int = 0
var is_leaving: bool = false

func _ready() -> void:
	visible = false

func start(view_width: float, difficulty: int) -> void:
	width = view_width
	level = difficulty
	full_power = POWERS[level]
	power = full_power
	time = 0.0
	next_drop = DROP_WAITS[level]
	position = Vector2(0, START_Y)
	visible = true

func advance(delta: float) -> void:
	time += delta
	var swing := minf(SWING, width / 2.0 - HALF.x - 8.0)
	position.x = sin(time * SWING_SPEED) * swing
	position.y = lerpf(position.y, START_Y * 1.2 if is_leaving else REST_Y, minf(1.0, delta * 2.2))
	next_drop -= delta
	if next_drop <= 0.0 and not is_leaving:
		_drop()
	queue_redraw()

func _drop() -> void:
	next_drop = DROP_WAITS[level] - 0.3 * stage()
	var kinds: Array = DROPS[drops % DROPS.size()].duplicate()
	drops += 1
	if drops % 3 == 0:
		kinds[1] = "G"
	if stage() > 0:
		kinds.append(EXTRA_DROP)
	dropped.emit(kinds, position + Vector2(0, HALF.y - 2.0))

func is_alive() -> bool:
	return visible and power > 0

func stage() -> int:
	return clampi(STAGES - ceili(float(power) * STAGES / full_power), 0, STAGES - 1)

func covers(at: Vector2, margin: float = 0.0) -> bool:
	return absf(at.x - position.x) < HALF.x + margin and absf(at.y - position.y) < HALF.y + margin

func bolt_place() -> Vector2:
	return position + BOLTS[_lit_bolt()]

func _lit_bolt() -> int:
	return int(time / BOLT_TIME) % BOLTS.size()

func take_shot(x: float) -> bool:
	var is_bolt := absf(x - bolt_place().x) < BOLT_REACH
	hurt(BOLT_DAMAGE if is_bolt else 1)
	return is_bolt

func feel_blast(at: Vector2) -> void:
	if at.distance_to(position) < BLAST_REACH:
		hurt(BLAST_DAMAGE)

func hurt(amount: int) -> void:
	if not is_alive():
		return
	var old_stage := stage()
	power = maxi(0, power - amount)
	if power == 0:
		broke.emit()
	elif stage() > old_stage:
		cracked.emit()

func _draw() -> void:
	draw_texture_rect(GLOW, Rect2(Vector2(-84, -84), Vector2(168, 168)), false, Color(Color("2684ce"), 0.4))
	draw_texture_rect_region(PICTURE, Rect2(-SIZE / 2.0, SIZE), Rect2(Vector2(stage() * SIZE.x, 0), SIZE))
	for i in BOLTS.size():
		_draw_bolt(BOLTS[i], i == _lit_bolt() and is_alive())
	for i in POWER_BLOCKS:
		var is_left := float(power) / full_power > float(i) / POWER_BLOCKS
		draw_rect(Rect2(-44 + i * 6, -63, 5, 3), BLUE if is_left else SHUT)

func _draw_bolt(at: Vector2, is_lit: bool) -> void:
	draw_rect(Rect2(at - Vector2(7, 5), Vector2(14, 10)), EMPTY)
	draw_rect(Rect2(at - Vector2(5, 7), Vector2(10, 14)), EMPTY)
	draw_rect(Rect2(at - Vector2(5, 4), Vector2(10, 8)), LIT if is_lit else SHUT)
	draw_rect(Rect2(at - Vector2(4, 5), Vector2(8, 10)), LIT if is_lit else SHUT)
	if not is_lit:
		return
	draw_rect(Rect2(at - Vector2(3, 3), Vector2(5, 4)), SHINE)
	draw_rect(Rect2(at - Vector2(3, 3), Vector2(2, 2)), WHITE)
	draw_texture_rect(BOLT_GLOW, Rect2(at - Vector2(24, 24), Vector2(48, 48)), false, Color(LIT, 0.5))
