class_name CosmeticAsteroid extends RigidBody2D

@onready var particles: CPUParticles2D = $Particles
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var explosion_sprite: AnimatedSprite2D = $Explosion
@onready var audio_stream: AudioStreamPlayer2D = $Boom
var target_point: Vector2 = Vector2.ZERO
const MINIMUM_DISTANCE_FROM_SHIP: float = 700.0
var movement_speed_min: float = 350.0
var movement_speed_max: float = 600.0
const BOTTOM_THRESHOLD: float = 100.0
const TOP_THRESHOLD: float = 100.0
var current_speed: float = 0.0
var _impacted: bool = false

signal impacted_ship

func _ready() -> void:
	self.body_entered.connect(_on_body_entered)
	particles.finished.connect(_on_particles_finished)
	explosion_sprite.animation_finished.connect(explosion_sprite.hide)
	var parent = get_parent()
	if parent is Node2D:
		target_point = parent.global_position
	else:
		target_point = get_parent().global_position
	
	_init_location()

func _init_location() -> void:
	var random_angle = randf_range(0, TAU)
	var random_distance = randf_range(MINIMUM_DISTANCE_FROM_SHIP, MINIMUM_DISTANCE_FROM_SHIP * 1.5)
	
	var offset = Vector2(cos(random_angle), sin(random_angle)) * random_distance
	var initial_position = target_point + offset
	
	initial_position.y = clamp(
		initial_position.y,
		target_point.y - TOP_THRESHOLD,
		target_point.y + BOTTOM_THRESHOLD
	)
	
	var distance_after_clamp = initial_position.distance_to(target_point)
	if distance_after_clamp < MINIMUM_DISTANCE_FROM_SHIP:
		var x_offset = sqrt(pow(MINIMUM_DISTANCE_FROM_SHIP, 2) - pow(initial_position.y - target_point.y, 2))
		if randf() > 0.5:
			x_offset = -x_offset
		initial_position.x = target_point.x + x_offset
	
	global_position = initial_position
	current_speed = randf_range(movement_speed_min, movement_speed_max)
	
	look_at(target_point)

func _physics_process(_delta: float) -> void:
	if _impacted:
		linear_velocity = Vector2.ZERO
		angular_velocity = 0.0
		return
	
	var direction = (target_point - global_position).normalized()
	linear_velocity = direction * current_speed

func _on_body_entered(body: Node2D) -> void:
	if body.name == "ShipExternalCollision":
		animated_sprite.visible = false
		particles.emitting = true
		explosion_sprite.global_rotation = 0.0
		explosion_sprite.visible = true
		explosion_sprite.play("default")
		_impacted = true
		impacted_ship.emit()
		audio_stream.pitch_scale = randf_range(0.6, 0.85)
		audio_stream.play()

func _on_particles_finished() -> void:
	queue_free()
