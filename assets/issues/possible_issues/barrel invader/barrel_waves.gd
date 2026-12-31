## Runs the round: rings, rows and a dive, then the big barrel. Measured in the barrels' own pixels from the middle of the screen.
class_name BarrelWaves extends Node2D

const PICTURES := {
	Barrel.Kind.NORMAL: preload("res://assets/issues/possible_issues/barrel invader/barrels/normal barrel/neutral barrel.png"),
	Barrel.Kind.HARD: preload("res://assets/issues/possible_issues/barrel invader/barrels/reinforced/reinforced barrel.png"),
	Barrel.Kind.TNT: preload("res://assets/issues/possible_issues/barrel invader/barrels/tnt/tnt barrels.png"),
	Barrel.Kind.GOLD: preload("res://assets/issues/possible_issues/barrel invader/barrels/nuke/nuke barrel.png"),
}
const CELLS := {
	Barrel.Kind.NORMAL: Vector2(26, 32), Barrel.Kind.HARD: Vector2(34, 40),
	Barrel.Kind.TNT: Vector2(34, 40), Barrel.Kind.GOLD: Vector2(34, 40),
}
const GLOW := preload("res://assets/HUD/glows/glow_24.png")
const GLOWS := {
	Barrel.Kind.HARD: Color("36b5f540"), Barrel.Kind.TNT: Color("ff4d4f73"), Barrel.Kind.GOLD: Color("ffb54773"),
}
const SOUNDS := {
	"pop": preload("res://assets/issues/possible_issues/whack a mole/pop.wav"),
	"gold": preload("res://assets/issues/possible_issues/whack a mole/gold pop.wav"),
	"blast": preload("res://assets/issues/possible_issues/barrel invader/barrels/tnt/tntexplode.mp3"),
	"hurt": preload("res://assets/issues/possible_issues/tempest/assets/sfx/sfx_health_decreased.wav"),
	"step": preload("res://assets/issues/possible_issues/barrel invader/sounds/step.wav"),
	"clink": preload("res://assets/issues/possible_issues/barrel invader/sounds/clink.wav"),
}
const STEP_PITCHES: Array[float] = [1.0, 0.89, 0.8, 0.75]
const HIGHEST_NOTE: int = 12

const TOP: float = -145.0
const BOTTOM: float = 195.0
const SHOT_REACH := Vector2(14, 16)
const SHIP_MIDDLE := Vector2(0, -26)
const SHIP_REACH: float = 24.0
const BLAST_REACH: float = 46.0
const CHAIN_WAIT: float = 0.45
const SMALLEST_CHAIN: int = 3
const BEST_CHAIN_POWER: int = 5
const BARRELS_PER_POWER: int = 4
const REST: float = 0.6
const DROP_SPEEDS: Array[float] = [1.1, 1.2, 1.3, 1.42]
const BREAK_BLASTS: Array[Vector2] = [Vector2(-26, -20), Vector2(24, 14), Vector2(-8, 34), Vector2(6, -6)]
const BREAK_WAIT: float = 0.36
const ENDING_REST: float = 0.9
const CRACK := Color("070918")

@export var game: BarrelInvader
@export var ship: Ship
@export var shots: Node2D
@export var big_barrel: BigBarrel
@export var effects: BarrelEffects

var barrels: Array[Barrel] = []
var formation: Formation
var next_formations: Array = [RingFormation, RowsFormation, DiveFormation]
var is_running: bool = false
var rest: float = 0.0
var level: int = 0
var chain: int = 0
var chain_for: float = 0.0
var chain_at: Vector2
var _players: Array[AudioStreamPlayer] = []

func _ready() -> void:
	for i in 10:
		var player := AudioStreamPlayer.new()
		player.bus = &"Sound FX"
		add_child(player)
		_players.append(player)
	game.game_started.connect(_start)
	big_barrel.dropped.connect(_on_dropped)
	big_barrel.cracked.connect(_on_cracked)
	big_barrel.broke.connect(_on_big_barrel_broke)

func _start() -> void:
	level = game.parent_issue.level()
	is_running = true
	_next_formation()

func view_width() -> float:
	return get_viewport_rect().size.x / get_global_transform_with_canvas().get_scale().x

func _physics_process(delta: float) -> void:
	if not is_running:
		return
	_move(delta)
	if game.is_playing:
		_check_shots()
		_check_ship()
		_follow_round(delta)
	_count_chain(delta)
	queue_redraw()

func _move(delta: float) -> void:
	if formation:
		formation.advance(delta, _ship_place())
	if big_barrel.is_alive():
		big_barrel.is_leaving = not game.is_playing
		big_barrel.advance(delta)
	for barrel in barrels:
		if barrel.is_loose:
			barrel.speed = barrel.speed.move_toward(barrel.top_speed, barrel.gain * delta)
			barrel.at += barrel.speed * delta
			barrel.turn += barrel.spin * delta
		if barrel.at.y > BOTTOM:
			barrel.is_gone = true
	for barrel in barrels:
		barrel.fuse -= delta
		if barrel.fuse <= 0.0 and not barrel.is_gone:
			_break(barrel)
	barrels = barrels.filter(func(barrel): return not barrel.is_gone)

func _follow_round(delta: float) -> void:
	if formation == null or not formation.is_over():
		return
	rest -= delta
	if rest <= 0.0:
		_next_formation()

func _next_formation() -> void:
	rest = REST
	if next_formations.is_empty():
		formation = null
		game.announce("The big barrel")
		big_barrel.start(view_width(), level)
		return
	formation = next_formations.pop_front().new(view_width(), level)
	barrels.append_array(formation.barrels)
	game.announce(formation.title)
	if formation is RowsFormation:
		formation.stepped.connect(func(step): _sound("step", STEP_PITCHES[step % STEP_PITCHES.size()], -4.0))

func _ship_place() -> Vector2:
	return to_local(ship.rb.global_position) + SHIP_MIDDLE

func _check_shots() -> void:
	for shot: Pew in shots.get_children():
		if shot.is_spent:
			continue
		var at := to_local(shot.global_position)
		var barrel := _barrel_at(at)
		if barrel:
			shot.land()
			_shoot(barrel, at)
		elif big_barrel.is_alive() and big_barrel.covers(at):
			shot.land()
			_shoot_big_barrel(at)

func _barrel_at(at: Vector2) -> Barrel:
	for barrel in barrels:
		var away := (barrel.at - at).abs()
		if not barrel.is_gone and barrel.at.y > TOP and away.x < SHOT_REACH.x and away.y < SHOT_REACH.y:
			return barrel
	return null

func _shoot(barrel: Barrel, at: Vector2) -> void:
	barrel.shots_left -= 1
	if barrel.shots_left <= 0:
		_break(barrel)
		return
	effects.pieces(at, 3, BarrelEffects.SHOT, 40.0)
	_sound("clink", 1.0, -10.0)

func _shoot_big_barrel(at: Vector2) -> void:
	var bolt := big_barrel.bolt_place()
	if big_barrel.take_shot(at.x):
		effects.pieces(Vector2(at.x, bolt.y), 7, BarrelEffects.GOLD, 80.0)
		_sound("clink", 1.3, -7.0)
	else:
		effects.pieces(at, 2, BarrelEffects.BLUE, 36.0)
		_sound("clink", 0.8, -14.0)

func _check_ship() -> void:
	var at := _ship_place()
	for barrel in barrels:
		if not barrel.is_gone and ((barrel.at - at) * Vector2(1, 0.9)).length() < SHIP_REACH:
			_crash(barrel)
	if big_barrel.is_alive() and big_barrel.covers(at, 8.0):
		_hit_ship()

func _crash(barrel: Barrel) -> void:
	barrel.is_gone = true
	if barrel.kind == Barrel.Kind.TNT:
		_explode(barrel.at)
	else:
		effects.pieces(barrel.at, 12, BarrelEffects.BLUE, 70.0)
	_hit_ship()

func _hit_ship() -> void:
	if ship.take_hit():
		_sound("hurt")

func _break(barrel: Barrel) -> void:
	barrel.is_gone = true
	var is_chained := barrel.has_fuse()
	if is_chained:
		chain += 1
		chain_for = CHAIN_WAIT
		chain_at = barrel.at
	game.add_broken_barrel(game.parent_issue.screen_place(self, barrel.at), 0 if is_chained else _power_of(barrel))
	match barrel.kind:
		Barrel.Kind.TNT:
			_explode(barrel.at)
		Barrel.Kind.GOLD:
			effects.pieces(barrel.at, 16, BarrelEffects.GOLD, 80.0)
			game.add_gun()
			_sound("gold")
		_:
			effects.pieces(barrel.at, 12, BarrelEffects.BLUE, 70.0)
			_sound("pop", pow(2.0, mini(chain, HIGHEST_NOTE) / 12.0), -4.0)

func _power_of(barrel: Barrel) -> int:
	if barrel.kind != Barrel.Kind.NORMAL:
		return 1
	return 1 if game.broken_barrels % BARRELS_PER_POWER == 0 else 0

func _explode(at: Vector2) -> void:
	effects.explosion(at)
	effects.pieces(at, 14, BarrelEffects.FIRE, 110.0)
	game.shake(0.7)
	_sound("blast", 1.0, -6.0)
	for other in barrels:
		if not other.is_gone and other.at.distance_to(at) < BLAST_REACH:
			other.light_fuse(randf_range(0.07, 0.12))
	big_barrel.feel_blast(at)

func _count_chain(delta: float) -> void:
	if chain == 0:
		return
	chain_for -= delta
	if chain_for > 0.0:
		return
	if chain >= SMALLEST_CHAIN:
		var power := mini(BEST_CHAIN_POWER, ceili(chain / 2.0))
		game.give_bonus("Chain x%d  +%d%%" % [chain, power], power, game.parent_issue.screen_place(self, chain_at))
	chain = 0

func _on_dropped(kinds: Array, at: Vector2) -> void:
	for i in kinds.size():
		var side := i - (kinds.size() - 1) / 2.0
		var barrel := Barrel.new(Barrel.LETTERS[kinds[i]], at + Vector2(side * 30.0, 0))
		barrel.let_go(Vector2(side * randf_range(26, 58), randf_range(48, 70)) * DROP_SPEEDS[level])
		barrels.append(barrel)
	_sound("step", 0.8)

func _on_cracked() -> void:
	game.shake(1.0)
	effects.pieces(big_barrel.position, 40, BarrelEffects.BLUE, 130.0)
	_sound("blast", 0.8, -6.0)

func _on_big_barrel_broke() -> void:
	game.break_big_barrel(game.parent_issue.screen_place(big_barrel))
	_clear_barrels()
	for place in BREAK_BLASTS:
		effects.explosion(big_barrel.position + place, 2)
		game.shake(0.7)
		_sound("blast", 0.9, -5.0)
		await get_tree().create_timer(BREAK_WAIT, false).timeout
	big_barrel.visible = false
	effects.pieces(big_barrel.position, 110, BarrelEffects.BLUE + BarrelEffects.GOLD, 210.0)
	game.shake(1.0)
	await get_tree().create_timer(ENDING_REST, false).timeout
	game.finish_game()

func _clear_barrels() -> void:
	for barrel in barrels:
		barrel.is_gone = true
		effects.pieces(barrel.at, 12, BarrelEffects.BLUE, 70.0)

func _sound(sound_name: String, pitch: float = 1.0, volume: float = 0.0) -> void:
	for player in _players:
		if player.playing:
			continue
		player.stream = SOUNDS[sound_name]
		player.pitch_scale = pitch
		player.volume_db = volume
		player.play()
		return

func _draw() -> void:
	for barrel in barrels:
		_draw_barrel(barrel)

func _draw_barrel(barrel: Barrel) -> void:
	var cell: Vector2 = CELLS[barrel.kind]
	var is_lit := barrel.kind == Barrel.Kind.TNT and barrel.has_fuse()
	draw_set_transform(barrel.at.round(), barrel.turn)
	if GLOWS.has(barrel.kind):
		draw_texture(GLOW, Vector2(-24, -24), GLOWS[barrel.kind])
	draw_texture_rect_region(PICTURES[barrel.kind], Rect2(-cell / 2.0, cell), Rect2(Vector2(cell.x if is_lit else 0.0, 0), cell))
	if barrel.kind == Barrel.Kind.HARD:
		_draw_cracks(Barrel.HARD_SHOTS - barrel.shots_left)
	draw_set_transform(Vector2.ZERO)

func _draw_cracks(shots_taken: int) -> void:
	if shots_taken > 0:
		draw_rect(Rect2(-4, -6, 2, 7), CRACK)
		draw_rect(Rect2(-2, 0, 2, 6), CRACK)
	if shots_taken > 1:
		draw_rect(Rect2(4, -4, 2, 6), CRACK)
		draw_rect(Rect2(2, 2, 2, 7), CRACK)
