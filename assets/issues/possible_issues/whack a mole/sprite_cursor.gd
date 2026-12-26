## The hammer: it winds up, whips down, squashes against the mole and bounces back.
class_name SpriteCursor extends AnimatedSprite2D

const WIND_UP := {"time": 0.055, "turn": 20.0, "move": Vector2(2.4, -3.4), "stretch": Vector2(0.97, 1.03), "ease": Tween.EASE_OUT}
const STRIKE := {"time": 0.04, "turn": -50.0, "move": Vector2(-1.0, -0.5), "stretch": Vector2(1.04, 0.96), "ease": Tween.EASE_IN}
const SQUASH := {"time": 0.055, "turn": -47.0, "move": Vector2(-0.7, -0.5), "stretch": Vector2(1.1, 0.9), "ease": Tween.EASE_OUT}
const BOUNCE := {"time": 0.1, "turn": 12.0, "move": Vector2(1.0, -4.3), "stretch": Vector2(0.98, 1.03), "ease": Tween.EASE_OUT}
const SETTLE := {"time": 0.15, "turn": 0.0, "move": Vector2.ZERO, "stretch": Vector2.ONE, "ease": Tween.EASE_IN_OUT}
const HIT_TIME: float = WIND_UP.time + STRIKE.time
const READY_TURN: float = 7.0
const READY_LIFT: float = 1.0
const READY_SPEED: float = 16.0
const THUMP: float = 8.0
const THUMP_TIME: float = 0.3

@export var offset_from_cursor: Vector2 = Vector2.ZERO
@export var whack_a_mole: WhackAMole = null
@export var camera: Camera2D = null
@export var trail: HammerTrail = null

@onready var full_scale: Vector2 = scale
@onready var camera_rest: float = camera.offset.y

var turn: float = 0.0
var move: Vector2 = Vector2.ZERO
var stretch: Vector2 = Vector2.ONE
var _readiness: float = 0.0
var _result: StringName = &""
var _swing: Tween
var _thump: Tween

func _ready() -> void:
	animation_finished.connect(play.bind(&"default"))
	whack_a_mole.on_successful_hit.connect(func(): _result = &"hit")
	whack_a_mole.on_missed_hit.connect(func(): _result = &"miss")
	_place()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_start_swing()

func _process(delta: float) -> void:
	var is_ready := not _is_swinging() and whack_a_mole.is_hovering_a_mole()
	_readiness = move_toward(_readiness, 1.0 if is_ready else 0.0, delta * READY_SPEED)
	_place()

func _place() -> void:
	rotation_degrees = turn + READY_TURN * _readiness
	scale = full_scale * stretch
	global_position = get_global_mouse_position() + (offset_from_cursor + move + Vector2.UP * READY_LIFT * _readiness) * full_scale

func _is_swinging() -> bool:
	return _swing != null and _swing.is_running()

func _start_swing() -> void:
	if _swing:
		_swing.kill()
	_result = &""
	_swing = create_tween()
	_add_pose(WIND_UP)
	_add_pose(STRIKE)
	_swing.tween_callback(_land)
	for pose in [SQUASH, BOUNCE, SETTLE]:
		_add_pose(pose)

func _add_pose(pose: Dictionary) -> void:
	_swing.set_trans(Tween.TRANS_CUBIC).set_ease(pose.ease)
	_swing.tween_property(self, "turn", pose.turn, pose.time)
	_swing.parallel().tween_property(self, "move", pose.move, pose.time)
	_swing.parallel().tween_property(self, "stretch", pose.stretch, pose.time)

func _land() -> void:
	_place()
	trail.show_at(global_position, turn)
	if not _result.is_empty():
		play(&"default")
		play(_result)
	if _thump:
		_thump.kill()
	_thump = create_tween()
	_thump.tween_method(_push_camera, 0.0, THUMP_TIME, THUMP_TIME)

func _push_camera(time: float) -> void:
	var push := THUMP * exp(-time * 11.0) * cos(time * 34.0) if time < THUMP_TIME else 0.0
	camera.offset.y = camera_rest - push
