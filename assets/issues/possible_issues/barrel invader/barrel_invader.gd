class_name BarrelInvader extends Node2D

const MOST_HITS: int = 4
const TWO_GUNS_TIME: float = 6.0
const TIME_PIECES: int = 5

var parallax_background_offset: Vector2 = Vector2(0, 0)
@onready var parallax_background:  ParallaxBackgroundController = $ParallaxBackground
# @onready var ship_fuel: ShipFuel = $Ship/Fuel
@onready var parent_issue: Issue = get_parent()
@export var vector_offset: Vector2 = Vector2(0, 0)
var init_offset: Vector2 = Vector2(0, 0)
var is_playing: bool = false
var broken_barrels: int = 0
var hits: int = 0
var two_guns_for: float = 0.0

signal game_started

func _ready() -> void:
	parent_issue.issue_opened.connect(_on_game_start)
	parent_issue.draw_signs = _draw_signs
	if parent_issue.game_manager != null:
		parent_issue.game_manager.ship_health.on_health_change.connect(_on_health_change)

	if parent_issue != null:
		vector_offset = parent_issue.spawn_position
	
	init_offset = parallax_background.offset
	parallax_background.visible = false

func take_hit(power: int) -> void:
	hits += 1
	if parent_issue.game_manager != null:
		parent_issue.game_manager.ship_health.decrease_health(power)

func add_broken_barrel(at: Node2D, power: int) -> void:
	if parent_issue.is_finished:
		return
	broken_barrels += 1
	parent_issue.give_power(power)
	parent_issue.issue_noted.emit("+%d%%" % power, parent_issue.screen_place(at) + Vector2(-8, 0), PixelInk.LIGHT_TEAL, 2.0, true)

func give_two_guns() -> void:
	two_guns_for = TWO_GUNS_TIME

func finish_game() -> void:
	is_playing = false
	two_guns_for = 0.0
	var hit_words := "no hits" if hits == 0 else Issue.count_of(hits, "hit")
	if hits > MOST_HITS:
		parent_issue.finish_and_close(false, hit_words)
		return
	parent_issue.finish_and_close(true, "%s, %s" % [Issue.count_of(broken_barrels, "barrel"), hit_words])

func _draw_signs(signs: Signs) -> void:
	if two_guns_for <= 0.0:
		return
	var ship := parent_issue.screen_place($Ship.rb).round()
	signs.glow(ship, 62, Color("ffb52e"), 0.3)
	signs.ink.words_centered("Two guns", ship + Vector2(0, 46), PixelInk.GOLD, 2.0, true)
	for i in TIME_PIECES:
		var is_left := two_guns_for > TWO_GUNS_TIME * i / TIME_PIECES
		signs.ink.block(ship + Vector2(-22 + i * 9, 52), Vector2(7, 3), PixelInk.GOLD if is_left else Color("5b4a24"))

func _on_health_change(_old_fuel: float, new_fuel: float) -> void:
	if new_fuel <= 0 and parent_issue.is_open and not parent_issue.is_finished:
		parent_issue.issue_failed.emit()

func _process(delta: float) -> void:
	two_guns_for = maxf(0.0, two_guns_for - delta)
	parallax_background.offset = init_offset + (vector_offset * 2)

func _on_game_start() -> void:
	is_playing = true
	parallax_background.visible = true
	game_started.emit()
