## The rope he swings on. Only the drawing hangs and whips; the swing itself is worked out in the game.
class_name SwingRope extends RefCounted

const PIECES: int = 14
const GRAVITY: float = 900.0
const KEEP: float = 0.982
const ROUNDS: int = 14
const STEP: float = 1.0 / 60.0
const WHIP: float = 5.0
const FALL_TIME: float = 0.55

var points := PackedVector2Array()
var top: Vector2
var is_falling: bool = false
var fallen_for: float = 0.0
var _before := PackedVector2Array()
var _length: float = 0.0
var _owed: float = 0.0

func _init(hand: Vector2, target: Vector2) -> void:
	top = target
	for i in PIECES + 1:
		points.append(hand)
	_before = points.duplicate()

## Flies out from the hand in a straight line with a ripple running along it.
func fly(hand: Vector2, target: Vector2, progress: float) -> void:
	top = hand.lerp(target, progress)
	var side := (target - hand).normalized().orthogonal()
	for i in PIECES + 1:
		var along := float(i) / PIECES
		var ripple := sin(along * TAU * 1.5 + progress * 5.0) * WHIP * sin(along * PI)
		points[i] = top.lerp(hand, along) + side * ripple
	_before = points.duplicate()

func hang(delta: float, target: Vector2, hand: Vector2, slack: float) -> void:
	top = target
	_length = target.distance_to(hand) + maxf(0.0, slack)
	_run(delta, hand)

func let_go() -> void:
	is_falling = true

func fall(delta: float, target: Vector2) -> void:
	top = target
	fallen_for += delta
	_run(delta, Vector2.INF)

func strength() -> float:
	return clampf((FALL_TIME - fallen_for) / 0.3, 0.0, 1.0)

func is_gone() -> bool:
	return fallen_for >= FALL_TIME

func _run(delta: float, hand: Vector2) -> void:
	_owed = minf(_owed + delta, STEP * 4.0)
	while _owed >= STEP:
		_owed -= STEP
		_step(hand)
	points[0] = top
	if hand != Vector2.INF:
		points[PIECES] = hand

func _step(hand: Vector2) -> void:
	for i in range(1, PIECES + 1):
		var now := points[i]
		points[i] = now + (now - _before[i]) * KEEP + Vector2(0, GRAVITY * STEP * STEP)
		_before[i] = now
	for time in ROUNDS:
		points[0] = top
		if hand != Vector2.INF:
			points[PIECES] = hand
		_tie()

func _tie() -> void:
	var longest := _length / PIECES
	for i in PIECES:
		var gap := points[i + 1] - points[i]
		var extra := gap.length() - longest
		if extra <= 0.0:
			continue
		var pull := gap.normalized() * extra / 2.0
		points[i] += pull
		points[i + 1] -= pull
