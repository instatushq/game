class_name PartChoice extends Control

## After every third fix you pick one of two parts for the ship. Power waits while you choose.

const HULL := &"hull"
const FUSE := &"fuse"
const RUSH := &"rush"
const DASH := &"dash"
const PARTS := {
	HULL: ["Thicker hull", "Power drains", "20% slower"],
	FUSE: ["Spare fuse", "First mistake in", "a round is free"],
	RUSH: ["Rush pay", "Start in 10 sec", "for double XP"],
	DASH: ["Extra dash", "A fourth dash", "in Meteor dash"],
}
const FIXES_FOR_A_PART: int = 3
const MOST_HULLS: int = 3
const CHOICES: int = 2
const WAIT: float = 1.8
const CARD := Vector2(140, 124)
const TOP: float = 56.0
const GAP: float = 20.0
const EDGE: float = 8.0
const DIM := Color("0709188c")
const HULL_BLUES: Array[Color] = [Color("2684ce"), Color("1a62b0"), Color("36b5f5")]

@onready var game_manager: GameManager = owner.game_manager
@onready var issues: Issues = owner.issues

var _is_due: bool = false
var _wait: float = 0.0
var _buttons: Array[InkButton] = []
var _offered: Array[StringName] = []

func _ready() -> void:
	visible = false
	for i in CHOICES:
		var button := InkButton.new()
		button.pressed.connect(_take.bind(i))
		add_child(button)
		_buttons.append(button)
	issues.on_issue_resolved.connect(func(_zone: IssueArea2D, _issue: Issue) -> void:
		if game_manager.fixes % FIXES_FOR_A_PART == 0:
			_is_due = true
			_wait = WAIT
	)

func _process(delta: float) -> void:
	if visible:
		_place_cards()
		queue_redraw()
		return
	if not _is_due or game_manager.is_solving_puzzle or game_manager.is_dead_already:
		return
	_wait -= delta
	if _wait <= 0.0:
		_offer()

func _offer() -> void:
	_is_due = false
	_offered = _left_to_take()
	if _offered.size() < CHOICES:
		return
	_offered.shuffle()
	_offered.resize(CHOICES)
	game_manager.is_choosing_part = true
	_place_cards()
	visible = true

## The hull can get thicker a few times. The other parts only fit once.
func _left_to_take() -> Array[StringName]:
	var left: Array[StringName] = []
	for part: StringName in PARTS:
		var most := MOST_HULLS if part == HULL else 1
		if game_manager.parts.count(part) < most:
			left.append(part)
	return left

func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	var index: int = [KEY_1, KEY_2].find(event.physical_keycode)
	if index >= 0:
		_take(index)
		get_viewport().set_input_as_handled()

func _take(index: int) -> void:
	if not visible:
		return
	visible = false
	game_manager.take_part(_offered[index])

func _place_cards() -> void:
	var unit := size.y / Signs.SCREEN_HEIGHT
	var wide := size.x / unit
	var gap := clampf(wide - CARD.x * CHOICES - EDGE * 2.0, EDGE, GAP)
	var left := roundf((wide - CARD.x * CHOICES - gap) / 2.0)
	for i in CHOICES:
		_buttons[i].put(Rect2(Vector2(left + i * (CARD.x + gap), TOP), CARD), unit)

func _draw() -> void:
	var unit := size.y / Signs.SCREEN_HEIGHT
	var ink := PixelInk.new(self, unit)
	draw_rect(Rect2(Vector2.ZERO, size), DIM)
	for i in CHOICES:
		_draw_card(ink, i)
	ink.words_centered("Take one part", Vector2(size.x / unit / 2.0, TOP + CARD.y + 32.0), Color.WHITE, 2.0, true)

func _draw_card(ink: PixelInk, index: int) -> void:
	var at := _buttons[index].place.position
	var middle := at.x + CARD.x / 2.0
	var is_lit := _buttons[index].is_lit()
	var words: Array = PARTS[_offered[index]]
	ink.slab(at, CARD, true)
	if is_lit:
		ink.corners(at + CARD / 2.0, CARD / 2.0 + Vector2(4, 4), PixelInk.TEAL)
	_draw_part(ink, _offered[index], Vector2(middle, at.y + 28.0).round())
	ink.words_centered(words[0], Vector2(middle, at.y + 63), Color.WHITE, 2.0)
	ink.words_centered(words[1], Vector2(middle, at.y + 78), PixelInk.LAVENDER)
	ink.words_centered(words[2], Vector2(middle, at.y + 89), PixelInk.LAVENDER)
	ink.key(str(index + 1), Vector2(roundf(middle - PixelInk.KEY_TALL / 2.0), at.y + 98), is_lit)

func _draw_part(ink: PixelInk, part: StringName, at: Vector2) -> void:
	match part:
		HULL:
			for row in 3:
				for column in 3:
					var plate := at + Vector2(column * 11 - 16, row * 11 - 16)
					ink.block(plate, Vector2(10, 10), HULL_BLUES[(column + row) % 3])
					ink.block(plate, Vector2(10, 1), Color("a9e4ff"))
		FUSE:
			for y in [-17, 11]:
				ink.block(at + Vector2(-9, y), Vector2(18, 6), PixelInk.LAVENDER)
			ink.block(at + Vector2(-7, -11), Vector2(14, 22), PixelInk.ORANGE)
			ink.block(at + Vector2(-7, -11), Vector2(3, 22), PixelInk.GOLD)
			ink.bolt(at + Vector2(-2, -3), Color("7a3410"))
		RUSH:
			ink.disc(at, 18, Color("8c3a5c"))
			ink.disc(at, 15, PixelInk.ORANGE)
			ink.disc(at, 12, PixelInk.GOLD)
			ink.block(at + Vector2(-1, -9), Vector2(3, 11), Color("7a3410"))
			ink.block(at + Vector2(-1, 0), Vector2(8, 3), Color("7a3410"))
		DASH:
			for i in 4:
				var color := PixelInk.TEAL if i == 3 else Color("0e6e6a")
				for step in 7:
					ink.block(at + Vector2(i * 10 - 21 + (6 - absi(step - 3) * 2), step * 4 - 14), Vector2(6, 4), color)
