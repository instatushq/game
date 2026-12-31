class_name BarrelInvader extends Node2D

const MOST_HITS: int = 5
const FEWEST_BARRELS: int = 20
const MOST_GUNS: int = 3
const GUN_WORDS: Array[String] = ["", "Two guns", "Three guns"]
const BIG_BARREL_POWER: int = 15
const METER_PLACE := Rect2(0, 226, 84, 160)
const HINT_FROM_SHIP := Vector2(44, -34)
const SHAKE_REACH: float = 9.0
const SHAKE_FADE: float = 4.0

@onready var parent_issue: Issue = get_parent()
@onready var camera: Camera2D = $Camera2D
var is_playing: bool = false
var broken_barrels: int = 0
var hits: int = 0
var guns: int = 1
var is_big_barrel_broken: bool = false
var _shake: float = 0.0

signal game_started

func _ready() -> void:
	parent_issue.issue_opened.connect(parent_issue.wait_to_start)
	parent_issue.issue_started.connect(_begin)
	parent_issue.draw_signs = _draw_signs
	if parent_issue.game_manager != null:
		parent_issue.game_manager.ship_health.on_health_change.connect(_on_health_change)

func take_hit(power: int, at: Vector2) -> void:
	shake(1.0)
	if parent_issue.spend_fuse(at + Vector2(0, -40)):
		return
	hits += 1
	parent_issue.had_mistake = true
	guns = 1
	parent_issue.issue_noted.emit("-%d%%" % power, at + Vector2(0, -40), PixelInk.PALE_RED, 2.0, false)
	if parent_issue.game_manager != null:
		parent_issue.game_manager.ship_health.decrease_health(power)

func add_broken_barrel(at: Vector2, power: int) -> void:
	if parent_issue.is_finished:
		return
	broken_barrels += 1
	if power > 0:
		parent_issue.give_power(power)
		parent_issue.issue_noted.emit("+%d%%" % power, at + Vector2(-8, 0), PixelInk.LIGHT_TEAL, 1.5, true)

func give_bonus(words: String, power: int, at: Vector2) -> void:
	if parent_issue.is_finished:
		return
	parent_issue.give_power(power)
	parent_issue.bonus_won.emit()
	var margin := Vector2(100, 40)
	parent_issue.issue_noted.emit(words, at.clamp(margin, _screen_size() - margin), PixelInk.GOLD, 2.0, false)

func break_big_barrel(at: Vector2) -> void:
	is_big_barrel_broken = true
	broken_barrels += 1
	give_bonus("+%d%% bonus" % BIG_BARREL_POWER, BIG_BARREL_POWER, at + Vector2(0, 90))

func add_gun() -> void:
	guns = mini(guns + 1, MOST_GUNS)

func announce(words: String) -> void:
	parent_issue.issue_noted.emit(words, _screen_size() / 2.0, Color.WHITE, 2.0, false)

func shake(amount: float) -> void:
	if not Calm.is_on:
		_shake = maxf(_shake, amount)

func finish_game() -> void:
	if not is_playing:
		return
	is_playing = false
	var hit_words := "no hits" if hits == 0 else Issue.count_of(hits, "hit")
	var barrel_words := "Big barrel broken" if is_big_barrel_broken else Issue.count_of(broken_barrels, "barrel")
	var did_well := hits <= MOST_HITS and broken_barrels >= FEWEST_BARRELS
	parent_issue.finish_and_close(did_well, "%s, %s" % [barrel_words, hit_words])

func _draw_signs(signs: Signs) -> void:
	parent_issue.hero_place = parent_issue.screen_place($Ship.rb)
	parent_issue.hero_zoom = MiniGame.INSIDE_ZOOM
	if parent_issue.is_waiting:
		signs.show_how(parent_issue, parent_issue.hero_place + HINT_FROM_SHIP, [[false, "Move to fly"], [true, "Hold to shoot"]], MiniGame.MOUSE)
	if guns == 1:
		return
	var ship := parent_issue.screen_place($Ship.rb).round()
	signs.glow(ship, 62, Color("ffb547"), 0.3)
	var words := GUN_WORDS[guns - 1]
	var half := signs.ink.width(words, 1.5) / 2.0 + Signs.EDGE
	ship.x = clampf(ship.x, half, _screen_size().x - half)
	signs.ink.words_centered(words, ship + Vector2(0, 24), PixelInk.GOLD, 1.5, true)

func _screen_size() -> Vector2:
	var view := get_viewport_rect().size
	return view * Signs.SCREEN_HEIGHT / view.y

func _on_health_change(_old_fuel: float, new_fuel: float) -> void:
	if new_fuel <= 0 and parent_issue.is_open and not parent_issue.is_finished:
		parent_issue.issue_failed.emit()

func _process(delta: float) -> void:
	if parent_issue.is_waiting and Input.is_action_just_pressed("fire_cannon") and not get_viewport().gui_get_hovered_control() is BaseButton:
		parent_issue.start()
	parent_issue.is_under_meter = METER_PLACE.has_point(parent_issue.screen_place($Ship.rb))
	_shake = maxf(0.0, _shake - delta * SHAKE_FADE)
	var time := Time.get_ticks_msec() / 1000.0
	camera.offset = Vector2(sin(time * 91.0), cos(time * 77.0)) * _shake * _shake * SHAKE_REACH

func _begin() -> void:
	is_playing = true
	game_started.emit()
