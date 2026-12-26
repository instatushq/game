class_name Mole extends Button

signal mole_hit(mole: Mole)
signal mole_missed(mole: Mole)

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var timer: Timer = $Timer
@onready var hit_sound: AudioStreamPlayer = $HitSound
@onready var whack_sound: AudioStreamPlayer = $WhackSound
@onready var coming_up_sound: AudioStreamPlayer = $ComingUp
@onready var going_down_sound: AudioStreamPlayer = $GoingDown
@onready var pop_sound: AudioStreamPlayer = $PopSound
@onready var parent: WhackAMole = get_parent()

var is_player_on_cooldown: bool = false

enum MoleState {DOWN, UP, OUT}
enum Kind {MOLE, GOLD, ASTRONAUT}
var current_state: MoleState = MoleState.DOWN
var is_active: bool = true
var kind: Kind = Kind.MOLE
var pace: float = 1.0
var _astronaut_hole := Control.new()
var _astronaut := Sprite2D.new()
var _astronaut_move: Tween
var _pop := MolePop.new()

var is_game_started: bool = false

const MIN_TIME_BETWEEN_APPEARANCES = 1.0
const MAX_TIME_BETWEEN_APPEARANCES = 3.0
const MIN_TIME_OUTSIDE = 0.5
const MAX_TIME_OUTSIDE = 1.5
const GOLD_CHANCE: float = 0.14
const ASTRONAUT_CHANCES: Array[float] = [0.12, 0.15, 0.18, 0.2]
const GOLD_LOOK := preload("res://assets/issues/possible_issues/whack a mole/gold_mole.gdshader")
const ASTRONAUT := preload("res://assets/astronaut/sprites/halting.png")
const ASTRONAUT_PART := Rect2(26, 20, 36, 30)
const ASTRONAUT_ZOOM: float = 3.75
const POP := preload("res://assets/issues/possible_issues/whack a mole/pop.wav")
const GOLD_POP := preload("res://assets/issues/possible_issues/whack a mole/gold pop.wav")
const POP_PLACE := Vector2(77.5, 47)
const HIGHEST_NOTE: int = 9

func _ready() -> void:
	z_index = 0
	parent.on_game_started.connect(func(): is_game_started = true)
	self_modulate = Color.WHITE
	pressed.connect(_on_pressed)
	timer.timeout.connect(_on_timer_timeout)
	animated_sprite.animation_finished.connect(_on_animation_finished)

	animated_sprite.play("down")
	animated_sprite.material = ShaderMaterial.new()
	animated_sprite.material.shader = GOLD_LOOK
	_add_astronaut()
	_add_pop()

	_start_random_timer()

func _add_astronaut() -> void:
	_astronaut.texture = ASTRONAUT
	_astronaut.region_enabled = true
	_astronaut.region_rect = ASTRONAUT_PART
	_astronaut.centered = false
	_astronaut.scale = Vector2.ONE * ASTRONAUT_ZOOM / get_parent().scale.x
	_astronaut_hole.size = ASTRONAUT_PART.size * _astronaut.scale
	_astronaut_hole.position = Vector2((size.x - _astronaut_hole.size.x) / 2.0, size.y * 0.72 - _astronaut_hole.size.y)
	_astronaut_hole.clip_contents = true
	_astronaut_hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_astronaut.position.y = _astronaut_hole.size.y
	_astronaut.visible = false
	_astronaut_hole.add_child(_astronaut)
	add_child(_astronaut_hole)

## The pieces fly over every mole and under the hammer.
func _add_pop() -> void:
	_pop.scale = animated_sprite.scale
	_pop.position = position + animated_sprite.position + POP_PLACE * animated_sprite.scale
	parent.add_child.call_deferred(_pop)

func _burst() -> void:
	_pop.start(kind == Kind.GOLD)
	pop_sound.stream = GOLD_POP if kind == Kind.GOLD else POP
	pop_sound.pitch_scale = pow(2.0, mini(parent.streak - 1, HIGHEST_NOTE) / 12.0)
	pop_sound.play()

func _move_astronaut(is_up: bool) -> void:
	if _astronaut_move:
		_astronaut_move.kill()
	_astronaut_move = create_tween()
	_astronaut.visible = true
	_astronaut_move.tween_property(_astronaut, "position:y", 0.0 if is_up else _astronaut_hole.size.y, 0.14)
	_astronaut_move.tween_callback(func(): _astronaut.visible = is_up)

func _choose_kind() -> void:
	kind = Kind.MOLE
	var roll := randf()
	if roll < ASTRONAUT_CHANCES[DifficultyManager.current_difficulty]:
		kind = Kind.ASTRONAUT
	elif roll > 1.0 - GOLD_CHANCE:
		kind = Kind.GOLD
	animated_sprite.material.set_shader_parameter("is_gold", kind == Kind.GOLD)
	animated_sprite.visible = kind != Kind.ASTRONAUT

func is_out() -> bool:
	return current_state != MoleState.DOWN

func set_active(active: bool) -> void:
	is_active = active
	if not active:
		timer.stop()
		_set_state(MoleState.DOWN)
	elif current_state == MoleState.DOWN:
		_start_random_timer()

func _on_pressed() -> void:
	if not is_active or is_player_on_cooldown:
		return
		
	match current_state:
		MoleState.OUT:
			mouse_filter = Control.MOUSE_FILTER_IGNORE
			mole_hit.emit(self)
			current_state = MoleState.DOWN
			_start_random_timer()
			await get_tree().create_timer(0.025).timeout
			_move_astronaut(false)
			animated_sprite.play("down")
			animated_sprite.frame = animated_sprite.sprite_frames.get_frame_count("down") - 1
			if kind == Kind.ASTRONAUT:
				hit_sound.play()
				whack_sound.play()
			else:
				_burst()
		_:
			mole_missed.emit(self)

func _on_timer_timeout() -> void:
	if not is_active:
		return
		
	match current_state:
		MoleState.DOWN:
			_set_state(MoleState.UP)
		MoleState.OUT:
			_set_state(MoleState.DOWN)
			_start_random_timer()

func _on_animation_finished() -> void:
	if not is_active:
		return
		
	match animated_sprite.animation:
		"up":
			_set_state(MoleState.OUT)
			timer.start(randf_range(MIN_TIME_OUTSIDE, MAX_TIME_OUTSIDE) * lerpf(pace, 1.0, 0.4))
			mouse_filter = Control.MOUSE_FILTER_STOP
		"out":
			if current_state == MoleState.OUT:
				animated_sprite.self_modulate = Color(0, 0, 0, 1)
				_set_state(MoleState.DOWN)
				_start_random_timer()

func _set_state(new_state: MoleState) -> void:
	current_state = new_state
	match current_state:
		MoleState.DOWN:
			animated_sprite.play("down")
			_move_astronaut(false)
			await get_tree().create_timer(0.15).timeout
			if is_game_started: going_down_sound.play()
			mouse_filter = Control.MOUSE_FILTER_IGNORE
		MoleState.UP:
			_choose_kind()
			animated_sprite.play("up")
			if kind == Kind.ASTRONAUT: _move_astronaut(true)
			if is_game_started: coming_up_sound.play()
		MoleState.OUT:
			animated_sprite.play("out")

func _start_random_timer() -> void:
	if is_active:
		timer.start(randf_range(MIN_TIME_BETWEEN_APPEARANCES, MAX_TIME_BETWEEN_APPEARANCES) * pace)

func get_adjacent_node_name() -> String:
	var index: int = int(name)
	return str(index + 4) if index < 4 else str(index - 3)
