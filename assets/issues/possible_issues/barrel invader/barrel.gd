class_name Barrel extends RefCounted

enum Kind { NORMAL, HARD, TNT, GOLD }

const LETTERS := {"n": Kind.NORMAL, "h": Kind.HARD, "T": Kind.TNT, "G": Kind.GOLD}
const HARD_SHOTS: int = 3
const NO_FUSE: float = INF

var kind: Kind
var at: Vector2
var turn: float = 0.0
var shots_left: int = 1
var fuse: float = NO_FUSE
var is_gone: bool = false
var is_loose: bool = false
var speed: Vector2 = Vector2.ZERO
var top_speed: Vector2 = Vector2.ZERO
var gain: float = INF
var spin: float = 0.0

func _init(barrel_kind: Kind, place: Vector2) -> void:
	kind = barrel_kind
	at = place
	if kind == Kind.HARD:
		shots_left = HARD_SHOTS

func let_go(new_speed: Vector2, speed_gain: float = INF) -> void:
	is_loose = true
	top_speed = new_speed
	gain = speed_gain
	spin = randf_range(-2.0, 2.0)

func light_fuse(time: float) -> void:
	if not has_fuse():
		fuse = time

func has_fuse() -> bool:
	return fuse < NO_FUSE
