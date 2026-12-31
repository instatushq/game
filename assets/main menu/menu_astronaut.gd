extends RigidBody2D

class_name MenuAstronaut

const HELLO_REACH: float = 70.0

@export var follow_speed: float = 10.0 
@export var protective_radius: float = 50.0
@export var max_velocity: float = 300.0  
@export var damping: float = 0.95  

@onready var astronaut_sprite = $SpriteContainer/Sprite
@onready var idle_timer: Timer = $SpriteContainer/Sprite/Timer
@onready var astronaut_local_position: Vector2 = astronaut_sprite.position

var is_moving: bool = false
var stand_away_from_mouse: bool = false

var max_movement_time_to_play_halt_animation: float = 0.6
var started_moving_timer: float = 0.0

signal movement_began
signal movement_ended

func _ready() -> void:
	idle_timer.stop()
	idle_timer.timeout.connect(handle_animation_idle_blink)
	movement_began.connect(handle_movement_began)
	movement_ended.connect(handle_movement_ended)
	
	linear_damp = 0.0
	angular_damp = 10.0
	freeze = false
	gravity_scale = 0.0

func _physics_process(_delta: float) -> void:
	var target_position = get_global_mouse_position() if not stand_away_from_mouse else get_global_mouse_position() + Vector2(40, 30)
	
	var distance_to_target = global_position.distance_to(target_position)
	if distance_to_target < protective_radius:
		if is_moving:
			movement_ended.emit()
			is_moving = false

		linear_velocity *= damping
		return

	if not is_moving:
		movement_began.emit()
		is_moving = true

	var direction = (target_position - global_position).normalized()
	
	var force = direction * follow_speed * 1000.0
	apply_central_force(force)
	
	if linear_velocity.length() > max_velocity:
		linear_velocity = linear_velocity.normalized() * max_velocity
	
	if direction.x > 0:
		astronaut_sprite.position.x = -astronaut_local_position.x
		astronaut_sprite.flip_h = false
		rotation = direction.angle()
	elif direction.x < 0:
		astronaut_sprite.position.x = astronaut_local_position.x
		astronaut_sprite.flip_h = true
		rotation = direction.angle() + PI

func _input(event: InputEvent) -> void:
	if stand_away_from_mouse or not event.is_action_pressed("fire_cannon") or get_viewport().gui_get_hovered_control() is BaseButton:
		return
	if global_position.distance_to(get_global_mouse_position()) < HELLO_REACH:
		Music.get_node("AstronautVoice").say(&"hello")

func handle_animation_idle_blink() -> void:
	astronaut_sprite.play("idle_blink")

func _on_sprite_animation_finished() -> void:
	if astronaut_sprite.animation == "idle_blink":
		astronaut_sprite.play("idle")
	elif astronaut_sprite.animation == "halting":
		astronaut_sprite.play("idle")
	elif astronaut_sprite.animation == "begin_flight":
		astronaut_sprite.play("flight")

func handle_movement_began() -> void:
	started_moving_timer = Time.get_unix_time_from_system()
	astronaut_sprite.play("begin_flight")

func handle_movement_ended() -> void:
	var time_now = Time.get_unix_time_from_system()
	var time_since_started_moving = time_now - started_moving_timer

	if time_since_started_moving < max_movement_time_to_play_halt_animation:
		astronaut_sprite.play("idle")
	else:
		astronaut_sprite.play("halting")
