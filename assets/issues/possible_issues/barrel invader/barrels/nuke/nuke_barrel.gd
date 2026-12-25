extends Node2D

@onready var barrel_body: BarrelBody = get_parent()
@export var explosion_scene: PackedScene = null

var triggered: bool = false

signal on_explosion_triggered

func _ready() -> void:
	on_explosion_triggered.connect(_on_explode)
	barrel_body.on_shot.connect(trigger_nuke)
	barrel_body.on_contact_explosion.connect(_on_contact_explosion)
	barrel_body.on_impact_ship.connect(_on_impact_ship)

func _on_contact_explosion(_body: Node2D, explosion_type: BarrelBody.EXPLOSION_TYPE, _intensity: ExplosionNuke.ExplosionIntensity) -> void:
	if explosion_type == BarrelBody.EXPLOSION_TYPE.TNT:
		on_explosion_triggered.emit()
	elif explosion_type == BarrelBody.EXPLOSION_TYPE.NUKE:
		on_explosion_triggered.emit()

func _on_explode() -> void:
	call_deferred("_spawn_explosion")
	barrel_body.call_deferred("queue_free")

func _on_impact_ship(_body: Node2D) -> void:
	on_explosion_triggered.emit()

func _spawn_explosion() -> void:
	if explosion_scene != null:
		var explosion = explosion_scene.instantiate()
		explosion.global_position = barrel_body.global_position
		barrel_body.get_parent().add_child(explosion)

func trigger_nuke() -> void:
	if triggered: return
	triggered = true
	barrel_body.break_for(2)
	barrel_body.game_manager.give_two_guns()
	on_explosion_triggered.emit()
