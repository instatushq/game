class_name Signs extends Control

const GLOWS := {
	24: preload("res://assets/HUD/glows/glow_24.png"),
	46: preload("res://assets/HUD/glows/glow_46.png"),
	62: preload("res://assets/HUD/glows/glow_62.png"),
}
const SCREEN_HEIGHT: float = 373.0
const EDGE: float = 6.0
const TAG_SIZE := Vector2(104, 52)
const TAG_ABOVE: float = 17.0
const HINT_WORDS_LEFT: float = 22.0
const HINT_DROP: float = 90.0
const TAG_MARGIN: float = 10.0
const SLAB_TALL: float = 68.0
const SLAB_ABOVE: float = 92.0
const HARD_WORDS: String = "Hard, double pay"
const HARD_TALL: float = 16.0
const HARD_INK := Color("2a1630")
const LOW_POWER: float = 25.0
const LOW_EDGE := Color("12041e3d")
const LOW_EDGE_STEPS: int = 6
const LOW_PULSE: Array[float] = [0.12, 0.24, 0.36, 0.24]
const HOW_TO_COLOR := Color("a8d0dc")
const KEY_FROM_COMPUTER := Vector2(26, 6)
const COMPUTER_PLACE := Rect2(-30, -4, 60, 54)
const SHIP_PANEL := Vector2(276, 90)
const SHIP_METER := Vector2(92, 218)
const NOTE_LIFE: float = 1.2
const FIX_LIFE: float = 1.8
const LEAVING_SIZE := Vector2(166, 56)
const LEAVING_BLOCKS: int = 18
const COUNT_TIME: float = 800.0
const LEAVING_EMPTY := Color("3a1a30")
const FIX_PLUSES := [Vector2(-31, -18), Vector2(22, -24), Vector2(49, 6), Vector2(-63, 16), Vector2(-17, -36)]

@onready var game_manager: GameManager = owner.game_manager
@onready var issues: Issues = owner.issues

var unit: float = 1.0
var ink: PixelInk
var _tappable: Array[Dictionary] = []
var _notes: Array[Dictionary] = []
var _fixes: Array[Dictionary] = []

func _ready() -> void:
	issues.on_issue_generated.connect(func(zone: IssueArea2D, _count: int) -> void:
		issues.issue_in(zone).issue_noted.connect(note)
	)
	issues.on_issue_resolved.connect(func(zone: IssueArea2D, issue: Issue) -> void:
		_fixes.append({"zone": zone, "words": "+%d" % issue.xp_won, "age": 0.0})
	)
	issues.on_issue_segment_success.connect(func(_zone: IssueArea2D, issue: Issue) -> void:
		if issue.shows_power_notes and not issue.is_finished:
			_show_power(issue.hp_revive_per_issue_segment)
	)
	issues.on_issue_segment_failed.connect(func(_zone: IssueArea2D, issue: Issue) -> void:
		if issue.shows_power_notes:
			_show_power(-issue.hp_loss_per_issue_segment_failed)
	)

func note(text: String, at: Vector2, color: Color, zoom: float = 2.0, has_plus: bool = false) -> void:
	_notes.append({"words": text, "at": at, "color": color, "zoom": zoom, "plus": has_plus, "age": 0.0})

func _show_power(amount: int) -> void:
	_notes = _notes.filter(func(mark): return not mark.has("power"))
	_notes.append({"words": "%+d%%" % amount, "at": Vector2(78, 250), "color": PixelInk.GOLD if amount > 0 else PixelInk.PALE_RED, "zoom": 2.0, "plus": amount > 0, "power": amount, "age": 0.0})

func _process(delta: float) -> void:
	for mark in _notes + _fixes:
		mark.age += delta
	_notes = _notes.filter(func(mark): return mark.age < NOTE_LIFE)
	_fixes = _fixes.filter(func(mark): return mark.age < FIX_LIFE)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if game_manager.is_solving_puzzle or game_manager.is_choosing_part or not event is InputEventMouseButton:
		return
	if not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	for place in _tappable:
		if place.rect.has_point(event.position / unit):
			issues.fly_and_open(place.zone, event.position)
			return

func _draw() -> void:
	_tappable.clear()
	unit = size.y / SCREEN_HEIGHT
	ink = PixelInk.new(self, unit)
	if game_manager.is_dead_already:
		return
	var issue := game_manager.opened_issue
	if issue == null:
		_draw_ship_signs()
		return
	if is_power_low():
		_draw_low_power()
	if issue.draw_signs.is_valid() and not issue.is_finished:
		issue.draw_signs.call(self)
	if not issue.is_finished:
		for mark in _notes:
			_draw_note(mark)
	if issue.is_hero_flying_in() and issue.leaving_for <= 0.0:
		HeroEntrance.draw(self, issue)
	elif issue.is_waiting:
		_draw_get_ready(issue)
	if issue.leaving_for > 0.0:
		_draw_leaving(issue)
	if issue.is_finished:
		_draw_result(issue)

func is_power_low() -> bool:
	return not game_manager.is_power_waiting() and game_manager.ship_health.health < LOW_POWER

## The dark closes in from the edges, with a red line that beats once a second.
func _draw_low_power() -> void:
	var view := Vector2(size.x / unit, SCREEN_HEIGHT)
	for i in LOW_EDGE_STEPS:
		var wide := 36.0 - i * 6.0
		_draw_edge(view, Vector2(wide, roundf(wide * 0.25)), LOW_EDGE)
	var beat := LOW_PULSE[Time.get_ticks_msec() / 250 % LOW_PULSE.size()]
	if Calm.is_on:
		beat = LOW_PULSE[1]
	for i in 3:
		_draw_edge(view, Vector2.ONE * (3.0 - i), Color(PixelInk.RED, beat))

func _draw_edge(view: Vector2, edge: Vector2, color: Color) -> void:
	for y in [0.0, view.y - edge.y]:
		ink.block(Vector2(0, y), Vector2(view.x, edge.y), color)
	for x in [0.0, view.x - edge.x]:
		ink.block(Vector2(x, edge.y), Vector2(edge.x, view.y - edge.y * 2.0), color)

## The rows stand next to the big astronaut, or at their own place when there is none.
func show_how(issue: Issue, at: Vector2, rows: Array, mouse: Texture2D) -> void:
	issue.show_how(rows, mouse)
	if not issue.is_hero_flying_in():
		hint(at, rows, mouse)

## Moves under the ship when there is no room next to it.
func hint(at: Vector2, rows: Array, mouse: Texture2D, alpha: float = 1.0, can_move: bool = true) -> void:
	if rows.is_empty():
		return
	var widest := hint_width(rows)
	if can_move and at.x + widest + EDGE > size.x / unit:
		at = Vector2((size.x / unit - widest) / 2.0, at.y + HINT_DROP)
	for i in rows.size():
		var top := (at + Vector2(0, i * 26)).round()
		draw_texture_rect_region(mouse, Rect2(top * unit, Vector2(14, 20) * unit), Rect2(14 if rows[i][0] else 0, 0, 14, 20), Color(1, 1, 1, alpha))
		ink.words(rows[i][1], top + Vector2(HINT_WORDS_LEFT, 15), Color(PixelInk.ICE, alpha), 2.0, true)

func hint_width(rows: Array) -> float:
	return rows.map(func(row: Array) -> float: return ink.width(row[1], 2.0)).max() + HINT_WORDS_LEFT

func _draw_leaving(issue: Issue) -> void:
	var corner := (Vector2(size.x / unit, SCREEN_HEIGHT) / 2.0 - LEAVING_SIZE / 2.0).round()
	ink.panel(corner, LEAVING_SIZE, PixelInk.RED)
	ink.words("Leaving", corner + Vector2(12, 19), Color.WHITE, 2.0)
	ink.words("-%d%%" % Issue.LEAVE_COST, corner + Vector2(LEAVING_SIZE.x - 34, 19), PixelInk.PALE_RED)
	var done := ceili(issue.leaving_for / Issue.LEAVE_TIME * LEAVING_BLOCKS)
	for i in LEAVING_BLOCKS:
		ink.block(corner + Vector2(12 + i * 8, 27), Vector2(6, 7), PixelInk.RED if i < done else LEAVING_EMPTY)
	ink.words("Tap Q to stay" if issue.is_leaving_by_tap else "Let go to stay", corner + Vector2(12, 47), PixelInk.LIGHT_BLUE, 1.0)

func glow(at: Vector2, radius: int, color: Color, strength: float) -> void:
	draw_texture_rect(GLOWS[radius], Rect2((at - Vector2(radius, radius)) * unit, Vector2(radius, radius) * 2.0 * unit), false, Color(color, strength))

func _draw_ship_signs() -> void:
	var near := issues.issue_in(issues.last_entered_zone)
	var taken: Array[Rect2] = []
	if near != null:
		taken.append(_near_place(near, _zone_place(issues.last_entered_zone)))
		taken.append(Rect2(_zone_place(issues.last_entered_zone) + KEY_FROM_COMPUTER, Vector2.ONE * PixelInk.KEY_TALL))
	for zone in issues.possible_zones:
		var issue := issues.issue_in(zone)
		if issue != null and issue != near:
			taken.append(_draw_tag(issue, zone, near != null, taken))
	if near != null:
		_draw_near_tag(near, issues.last_entered_zone, taken[0])
	for fix in _fixes:
		_draw_fix(fix)

func _zone_place(zone: IssueArea2D) -> Vector2:
	return (zone.get_global_transform_with_canvas() * zone.tag_position / unit).round()

## Keeps a tag on the screen, off the ship's panels and off the other tags.
func _tag_corner(tip: Vector2, tag_size: Vector2, taken: Array[Rect2]) -> Vector2:
	var room := Vector2(size.x / unit, SCREEN_HEIGHT) - tag_size - Vector2(EDGE, EDGE + 5.0)
	var corner := (tip - Vector2(tag_size.x / 2.0, tag_size.y + TAG_ABOVE)).clamp(Vector2(EDGE, EDGE), room)
	for panel in _panels():
		if panel.intersects(Rect2(corner, tag_size)):
			corner.x = clampf(panel.end.x + EDGE, EDGE, room.x)
	for other in taken:
		if other.intersects(Rect2(corner, tag_size)):
			corner.y = other.end.y + EDGE if other.position.y < tag_size.y + EDGE * 2.0 else other.position.y - tag_size.y - EDGE
	return corner.round()

func _panels() -> Array[Rect2]:
	return [
		Rect2(0, SCREEN_HEIGHT - SHIP_PANEL.y, SHIP_PANEL.x, SHIP_PANEL.y),
		Rect2(0, SCREEN_HEIGHT - SHIP_METER.y, SHIP_METER.x, SHIP_METER.y),
	]

func _is_hidden(at: Vector2) -> bool:
	if not Rect2(0, 0, size.x / unit, SCREEN_HEIGHT).has_point(at):
		return true
	return _panels().any(func(panel): return panel.has_point(at))

func _can_tap(zone: IssueArea2D, sign_place: Rect2) -> void:
	_tappable.append({"zone": zone, "rect": sign_place})
	var tip := _zone_place(zone)
	if not _is_hidden(tip):
		_tappable.append({"zone": zone, "rect": Rect2(tip + COMPUTER_PLACE.position, COMPUTER_PLACE.size)})

## Steps up and down by one pixel.
func _bob() -> float:
	return roundf(sin(Time.get_ticks_msec() / 260.0))

func _hard_tall(issue: Issue) -> float:
	return HARD_TALL if issue.is_hard else 0.0

func _draw_tag(issue: Issue, zone: IssueArea2D, is_dim: bool, taken: Array[Rect2]) -> Rect2:
	var tip := _zone_place(zone)
	var wide := maxf(ink.width(issue.title, 1.5), ink.width(issue.cause, 1.5)) + TAG_MARGIN * 2.0
	var tag_size := Vector2(maxf(TAG_SIZE.x, roundf(wide)), TAG_SIZE.y)
	var full_size := tag_size + Vector2(0, _hard_tall(issue))
	var corner := _tag_corner(tip, full_size, taken)
	var strength := 0.5 if is_dim else 1.0
	if _is_hidden(tip):
		_draw_pointer(Rect2(corner, full_size), tip, Color(PixelInk.RED, strength))
	else:
		var mark := tip + Vector2(-2, _bob())
		ink.block(mark - Vector2(0, 16), Vector2(4, 9), Color(PixelInk.RED, strength))
		ink.block(mark - Vector2(0, 5), Vector2(4, 4), Color(PixelInk.RED, strength))
	ink.slab(corner, tag_size)
	ink.words(issue.cause, corner + Vector2(TAG_MARGIN, 15), Color(PixelInk.PALE_RED, strength))
	ink.words(issue.title, corner + Vector2(TAG_MARGIN, 29), Color(Color.WHITE, strength))
	ink.words(issue.time_text(), corner + Vector2(TAG_MARGIN, 44), Color(PixelInk.LIGHT_BLUE, strength))
	ink.words_until("+%d%%" % issue.power, corner + Vector2(tag_size.x - TAG_MARGIN, 44), Color(PixelInk.GOLD, strength))
	if issue.is_hard:
		_draw_hard(corner + Vector2(0, tag_size.y), tag_size.x, strength)
	_can_tap(zone, Rect2(corner, full_size))
	return Rect2(corner, full_size)

func _draw_hard(corner: Vector2, wide: float, strength: float = 1.0) -> void:
	ink.block(corner + Vector2(0, 3), Vector2(wide, HARD_TALL - 3.0), PixelInk.ORANGE.darkened(1.0 - strength))
	ink.words_centered(HARD_WORDS, corner + Vector2(roundf(wide / 2.0), 13), HARD_INK)

## Points from the tag to a computer you can't see.
func _draw_pointer(tag: Rect2, tip: Vector2, color: Color) -> void:
	var middle := tag.get_center()
	var way := (tip - middle).normalized()
	var reach := minf(tag.size.x / 2.0 / maxf(absf(way.x), 0.01), tag.size.y / 2.0 / maxf(absf(way.y), 0.01))
	var at := (middle + way * (reach + 5.0 + _bob())).round()
	at = at.clamp(Vector2(4, 4), Vector2(size.x / unit, SCREEN_HEIGHT) - Vector2(4, 4))
	for i in 4:
		ink.block((at - way * i * 2.0 - Vector2.ONE * (i + 1.0)).round(), Vector2.ONE * (i + 1.0) * 2.0, color)

## A sign that hangs from the ceiling on two rods, with the key floating next to the computer.
func _draw_near_tag(issue: Issue, zone: IssueArea2D, place: Rect2) -> void:
	var corner := place.position
	ink.slab(corner, Vector2(place.size.x, SLAB_TALL), true)
	ink.words(issue.cause, corner + Vector2(12, 16), PixelInk.PALE_RED)
	ink.words(issue.title, corner + Vector2(12, 32), Color.WHITE, 2.0)
	ink.words(issue.how_to, corner + Vector2(12, 45), HOW_TO_COLOR, _how_to_zoom(issue))
	ink.words(issue.time_text(), corner + Vector2(12, 60), PixelInk.LIGHT_BLUE)
	ink.words("+%d%%" % issue.power, corner + Vector2(66, 60), PixelInk.GOLD)
	if issue.is_hard:
		_draw_hard(corner + Vector2(0, SLAB_TALL), place.size.x)
	ink.key("E", _zone_place(zone) + KEY_FROM_COMPUTER + Vector2(0, _bob()))
	_can_tap(zone, place)

func _near_place(issue: Issue, tip: Vector2) -> Rect2:
	var how_to_wide := ink.width(issue.how_to, _how_to_zoom(issue))
	var wide := maxf(maxf(ink.width(issue.title, 2.0), ink.width(issue.cause, 1.5)), how_to_wide) + 24.0
	var tall := SLAB_TALL + _hard_tall(issue)
	var corner := (tip - Vector2(wide / 2.0, SLAB_ABOVE + _hard_tall(issue))).round()
	corner.x = clampf(corner.x, EDGE, maxf(EDGE, size.x / unit - wide - EDGE))
	corner.y = maxf(corner.y, 8.0)
	return Rect2(corner, Vector2(roundf(wide), tall))

func _how_to_zoom(issue: Issue) -> float:
	return 1.5 if ink.width(issue.how_to, 1.5) + 30.0 + EDGE * 2.0 < size.x / unit else 1.0

func _draw_fix(fix: Dictionary) -> void:
	var alpha := clampf((FIX_LIFE - fix.age) * 3.0, 0.0, 1.0)
	var half := ink.width(fix.words, 3.0) / 2.0 + EDGE
	var at := _zone_place(fix.zone) + Vector2(3, 3)
	if _panels().any(func(panel): return panel.intersects(Rect2(at - Vector2(half, 24), Vector2(half * 2.0, 30)))):
		at.x = maxf(at.x, SHIP_PANEL.x + half)
		at.y = minf(at.y, SCREEN_HEIGHT - 30.0)
	at = at.clamp(Vector2(half, 44), Vector2(maxf(half, size.x / unit - half), SCREEN_HEIGHT - 12.0))
	at.y -= minf(fix.age, 0.5) * 16.0
	for i in FIX_PLUSES.size():
		var place: Vector2 = at + FIX_PLUSES[i] - Vector2(0, fix.age * (6.0 + i * 2.0))
		glow(place, 24, PixelInk.TEAL, 0.4 * alpha)
		ink.plus(place.round(), Color(PixelInk.TEAL, alpha * (1.0 - i * 0.12)))
	ink.words_centered(fix.words, at.round(), Color(PixelInk.GOLD, alpha), 3.0, true)

func _draw_note(mark: Dictionary) -> void:
	var color := Color(mark.color, clampf((NOTE_LIFE - mark.age) * 3.0, 0.0, 1.0))
	if mark.has("power"):
		var at: Vector2 = mark.at
		if mark.plus:
			glow(at + Vector2(-10, -6), 24, PixelInk.TEAL, 0.4 * color.a)
			ink.plus(at + Vector2(-10, -6), Color(PixelInk.TEAL, color.a))
		else:
			ink.block(at + Vector2(-14, -7), Vector2(9, 3), color)
		ink.words(mark.words, at, color, mark.zoom, true)
		return
	var place: Vector2 = (mark.at - Vector2(0, mark.age * 14.0)).round()
	if mark.plus:
		ink.plus(place - Vector2(8, 4), Color(PixelInk.TEAL, color.a))
		ink.words(mark.words, place, color, mark.zoom, true)
	else:
		ink.words_centered(mark.words, place, color, mark.zoom, true)

func _draw_get_ready(issue: Issue) -> void:
	var wide := maxf(112.0, ink.width(issue.how_to, 1.0) + 40.0)
	ink.panel(Vector2(62, 262), Vector2(wide, 34), PixelInk.BLUE)
	for i in 5:
		ink.block(Vector2(61 - i, 275 + i), Vector2(1, 9 - i * 2), PixelInk.BLUE)
	ink.words_centered(str(ceili(issue.starts_in)), Vector2(76, 288), PixelInk.GOLD, 3.0)
	ink.words("Get ready", Vector2(90, 275), Color.WHITE)
	ink.words(issue.how_to, Vector2(90, 288), PixelInk.LIGHT_BLUE, 1.0)

func _draw_result(issue: Issue) -> void:
	var middle := size.x / unit / 2.0
	var at := issue.result_place if issue.result_place.is_finite() else Vector2(middle, 310)
	at = at.clamp(Vector2(80, 20), Vector2(middle * 2.0 - 80.0, SCREEN_HEIGHT - 58.0)).round()
	var title := "Fixed!"
	var title_color := PixelInk.LIGHT_TEAL
	var power_color := PixelInk.GOLD
	var xp_color := PixelInk.LIGHT_TEAL
	if not issue.did_well:
		title = "Just fixed"
		title_color = PixelInk.ORANGE
		power_color = Color("c9a94a")
		xp_color = Color("6fc4bb")
	ink.words_centered(title, at, title_color, 2.0, true)
	ink.words_centered(issue.summary, at + Vector2(0, 14), PixelInk.ICE, 1.5, true)
	var won := game_manager.xp_for(issue)
	var counted := clampf((Time.get_ticks_msec() - issue.finished_at) / COUNT_TIME, 0.0, 1.0)
	var xp := "+%d XP" % won
	var power_width := 9.0 + ink.width("+%d%%" % issue.earned_power(), 1.5) + 12.0
	var left := at.x - (power_width + ink.width(xp, 1.5)) / 2.0
	ink.power(Vector2(roundf(left), at.y + 31), issue.earned_power(), power_color, true)
	ink.words("+%d XP" % roundi(won * ease(counted, 0.4)), Vector2(roundf(left + power_width), at.y + 31), xp_color, 1.5, true)
	if issue.is_best_round and counted >= 1.0:
		ink.words_centered("Your best round!", at + Vector2(0, 47), PixelInk.GOLD, 1.5, true)
