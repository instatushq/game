class_name WhackAMole extends Control

const FASTER_PACE: float = 0.55
const FASTER_TIME: float = 2.2
const ASTRONAUT_COST: int = 3
const MOST_MISSES: int = 4
const FASTER_PLACE := Vector2(-20, -58)
const GOLD_WORDS_PLACE := Vector2(38, -14)
const WARNING_TOP: float = 22.0
const ASTRONAUT_FRAME := Vector2(27, 25)
const DIVE_HOLE: int = 4
const DIVE_ENDS: float = 0.84
const DIVE_ZOOM: float = 0.55
const PUFF_TIME: float = 0.45
const PUFF: Array[Vector2] = [Vector2(-44, -24), Vector2(-27, -44), Vector2(-9, -56), Vector2(11, -52), Vector2(30, -42), Vector2(46, -22)]
const HINT_FROM_SCREEN := Vector2(-78, 129)

var moles: Array[Node] = []
var score: int = 0
var score_goal: int = 14000
var score_per_mole: int = 1
var is_on_cooldown_for_failing: bool = false
var is_playing: bool = false
@onready var cooldown_timer: Timer = $cooldown_timer
@onready var xp_progress_Bar: FlowContainer = $XPCounter
@onready var pc_face: AnimatedSprite2D = $AnimatedSprite2D/Face
@onready var pc_face_wink_timer: Timer = $"AnimatedSprite2D/Face/wink timer"
@onready var parent: Issue = get_parent().get_parent()
@export_range(0, 10) var revive_hp_every_n_mole_hit: int = 3
@export var progress_bar_color: Color = Color.WHITE
var mole_hit_count: int = 0
var misses: int = 0
var streak: int = 0
var is_fast: bool = false
var faster_for: float = 0.0
var puff_for: float = 0.0
var has_dived: bool = false

signal on_game_started
signal on_successful_hit
signal on_missed_hit

func _ready() -> void:
	parent.issue_opened.connect(parent.wait_to_start)
	parent.issue_started.connect(on_game_started.emit)
	parent.draw_signs = _draw_signs
	moles = get_children().filter(func(child): return child is Mole)
	for mole in moles:
		mole.mole_hit.connect(_on_mole_hit)
		mole.mole_missed.connect(_on_mole_missed)

	score_per_mole = randi_range(650, 800)
	_update_xp_counter()
	cooldown_timer.timeout.connect(_on_cooldown_timer_timeout)
	pc_face.animation_finished.connect(_on_pc_face_animation_finished)
	pc_face_wink_timer.start(randf_range(3, 5))
	for child in xp_progress_Bar.get_children():
		child.color = progress_bar_color

func _process(delta: float) -> void:
	if parent.is_waiting and Input.is_action_just_pressed("fire_cannon") and not get_viewport().gui_get_hovered_control() is TextureButton:
		parent.start()
	faster_for = maxf(0.0, faster_for - delta)
	puff_for = maxf(0.0, puff_for - delta)
	if parent.is_open and not Calm.is_on and parent.hero_arrived > DIVE_ENDS and not has_dived:
		_splash_in()

func _splash_in() -> void:
	has_dived = true
	puff_for = PUFF_TIME
	moles[DIVE_HOLE].going_down_sound.play()

func is_hovering_a_mole() -> bool:
	return moles.any(func(mole): return mole.current_state == Mole.MoleState.OUT and mole.is_hovered())

func _on_mole_hit(mole: Mole) -> void:
	if is_on_cooldown_for_failing or parent.is_finished: return
	if mole.kind == Mole.Kind.ASTRONAUT:
		if not parent.spend_fuse(parent.screen_place(mole, mole.size / 2.0)):
			parent.take_power(ASTRONAUT_COST)
		_on_mole_missed(mole)
		return
	on_successful_hit.emit()
	score += score_per_mole * (2 if mole.kind == Mole.Kind.GOLD else 1)
	if mole.kind == Mole.Kind.GOLD:
		parent.issue_noted.emit("x2", parent.screen_place(mole, mole.size / 2.0) + GOLD_WORDS_PLACE, PixelInk.GOLD, 1.5, false)
	mole_hit_count += 1
	streak += 1
	if revive_hp_every_n_mole_hit != 0 and mole_hit_count % revive_hp_every_n_mole_hit == 0:
		parent.on_issue_segment_success()
	_update_xp_counter()
	pc_face.play("hit")
	pc_face_wink_timer.stop()
	if score >= score_goal:
		_finish_game()
	elif score * 2 >= score_goal and not is_fast:
		_go_faster()

func _go_faster() -> void:
	is_fast = true
	faster_for = FASTER_TIME
	for mole in moles:
		mole.pace = FASTER_PACE

func _on_mole_missed(_mole: Mole) -> void:
	if not is_on_cooldown_for_failing and not parent.is_finished:
		misses += 1
		parent.had_mistake = true
		streak = 0
		is_on_cooldown_for_failing = true
		cooldown_timer.start(0.6)
		pc_face.play("miss")
		on_missed_hit.emit()
		pc_face_wink_timer.stop()
		for mole in moles:
			mole.is_player_on_cooldown = true
		await get_tree().create_timer(SpriteCursor.HIT_TIME, false).timeout
		$Miss.play()

func _finish_game() -> void:
	for mole in moles:
		mole.set_active(false)
	var miss_words := "no misses" if misses == 0 else Issue.count_of(misses, "miss", "misses")
	if misses > MOST_MISSES:
		parent.finish_and_close(false, miss_words)
		return
	parent.finish_and_close(true, "%s, %s" % [Issue.count_of(mole_hit_count, "hit"), miss_words])

func _draw_signs(signs: Signs) -> void:
	var screen := parent.screen_place(pc_face)
	var hole := parent.screen_place(moles[DIVE_HOLE], moles[DIVE_HOLE].hole_edge())
	parent.hero_place = hole
	parent.hero_hole_edge = hole.y
	parent.hero_zoom = DIVE_ZOOM
	if moles.any(func(mole): return mole.is_out() and mole.kind == Mole.Kind.ASTRONAUT):
		_draw_warning(signs, Vector2(screen.x, WARNING_TOP).round())
	if parent.is_waiting:
		signs.show_how(parent, screen + HINT_FROM_SCREEN, [[true, "Click to hit"]], MiniGame.MOUSE)
	for mole in moles:
		_draw_mole_signs(signs, mole)
	if puff_for > 0.0:
		_draw_puff(signs, hole)
	if faster_for > 0.0:
		signs.ink.words_centered("Faster!", screen + FASTER_PLACE, Color(PixelInk.ORANGE, minf(1.0, faster_for * 3.0)), 2.0)

func _draw_puff(signs: Signs, hole: Vector2) -> void:
	var age := 1.0 - puff_for / PUFF_TIME
	var part := 1.0 - pow(1.0 - age, 2.0)
	for i in PUFF.size():
		var wide := roundf(lerpf(8.0, 2.0, age))
		var at := hole + PUFF[i] * part + Vector2(0, 18.0 * age * age)
		signs.ink.block(at.round(), Vector2(wide, wide), PixelInk.LIGHT_TEAL if i % 2 == 0 else Color.WHITE)

func _draw_warning(signs: Signs, at: Vector2) -> void:
	var words := "Not the astronaut!"
	var half := roundf(signs.ink.width(words, 2.0) / 2.0) + 8.0
	signs.ink.panel(at - Vector2(half, 16), Vector2(half * 2.0, 22), PixelInk.RED)
	signs.ink.words_centered(words, at, PixelInk.PALE_RED, 2.0)

func _draw_mole_signs(signs: Signs, mole: Mole) -> void:
	if mole.current_state != Mole.MoleState.OUT:
		return
	var at := parent.screen_place(mole, mole.size / 2.0).round()
	if mole.kind == Mole.Kind.ASTRONAUT:
		signs.ink.corners(at - Vector2(0, 6), ASTRONAUT_FRAME, PixelInk.RED)
	if mole.kind == Mole.Kind.GOLD:
		signs.glow(at, 46, Color("ffb547"), 0.4)
		signs.ink.words_centered("x2", at + GOLD_WORDS_PLACE, PixelInk.GOLD, 1.5, true)
		for spark in [Vector2(-23, -20), Vector2(23, -14), Vector2(17, 16)]:
			signs.ink.block(at + spark - Vector2(1, 3), Vector2(2, 7), Color("ffe2a0"))
			signs.ink.block(at + spark - Vector2(3, 1), Vector2(7, 2), Color("ffe2a0"))
	if faster_for > 0.0:
		for side in [-1, 1]:
			signs.ink.block(at + Vector2(side * 22 - 1, -10), Vector2(2, 8), PixelInk.LIGHT_TEAL)
			signs.ink.block(at + Vector2(side * 26 - 1, -6), Vector2(2, 6), PixelInk.LIGHT_TEAL)

func _update_xp_counter() -> void:
	var percentage: float = float(score) / score_goal
	var xp_bar_max = xp_progress_Bar.get_child_count() * percentage
	for i in xp_progress_Bar.get_child_count():
		xp_progress_Bar.get_child(i).visible = i < xp_bar_max

func _on_cooldown_timer_timeout() -> void:
	is_on_cooldown_for_failing = false
	for mole in moles:
		mole.is_player_on_cooldown = false

func _on_pc_face_animation_finished() -> void:
	if pc_face.animation == "miss" or pc_face.animation == "hit":
		pc_face.play("default")
		pc_face_wink_timer.start(randf_range(3, 5))
	elif pc_face.animation == "wink":
		pc_face.play("default")


func _on_wink_timer_timeout() -> void:
	pc_face.play("wink")
	pc_face_wink_timer.start(randf_range(10, 15))
