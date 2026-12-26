class_name Signs extends Control

const GLOWS := {
	24: preload("res://assets/HUD/glows/glow_24.png"),
	46: preload("res://assets/HUD/glows/glow_46.png"),
	62: preload("res://assets/HUD/glows/glow_62.png"),
}
const INTERACT_KEY := preload("res://assets/issues/issue interaction.png")
const SCREEN_HEIGHT: float = 373.0
const EDGE: float = 6.0
const COMPUTER_SIZE := Vector2(1035, 336)
const TAG_SIZE := Vector2(104, 34)
const NEAR_TAG_SIZE := Vector2(166, 64)
const NOTE_LIFE: float = 1.2
const FIX_LIFE: float = 1.8
const FIX_PLUSES := [Vector2(-31, -18), Vector2(22, -24), Vector2(49, 6), Vector2(-63, 16), Vector2(-17, -36)]

@onready var game_manager: GameManager = owner.game_manager
@onready var issues: Issues = owner.issues

var unit: float = 1.0
var ink: PixelInk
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

func _draw() -> void:
	unit = size.y / SCREEN_HEIGHT
	ink = PixelInk.new(self, unit)
	if game_manager.is_dead_already:
		return
	var issue := game_manager.opened_issue
	if issue == null:
		_draw_ship_signs()
		return
	if issue.draw_signs.is_valid() and not issue.is_finished:
		issue.draw_signs.call(self)
	for mark in _notes:
		_draw_note(mark)
	if issue.is_waiting:
		_draw_power_waits()
	if issue.is_finished:
		_draw_result(issue)

func glow(at: Vector2, radius: int, color: Color, strength: float) -> void:
	draw_texture_rect(GLOWS[radius], Rect2((at - Vector2(radius, radius)) * unit, Vector2(radius, radius) * 2.0 * unit), false, Color(color, strength))

func _draw_ship_signs() -> void:
	var near := issues.issue_in(issues.last_entered_zone)
	for zone in issues.possible_zones:
		var issue := issues.issue_in(zone)
		if issue != null and issue != near:
			_draw_tag(issue, _zone_place(zone), near != null)
	if near != null:
		_draw_near_tag(near, _zone_place(issues.last_entered_zone))
	for fix in _fixes:
		_draw_fix(fix)
	if game_manager.streak > 1:
		var badge := "Streak x%d" % game_manager.streak
		var badge_width := ink.width(badge, 1.0) + 14.0
		ink.panel(Vector2(103, 289), Vector2(badge_width, 16), PixelInk.GOLD)
		ink.words_centered(badge, Vector2(103 + badge_width / 2.0, 300), PixelInk.GOLD, 1.0)

func _zone_place(zone: IssueArea2D) -> Vector2:
	return (zone.get_global_transform_with_canvas() * zone.tag_position / unit).round()

func _tag_corner(tip: Vector2, tag_size: Vector2) -> Vector2:
	var room := Vector2(size.x / unit, SCREEN_HEIGHT) - tag_size - Vector2(EDGE, EDGE + 5.0)
	var corner := (tip - Vector2(tag_size.x / 2.0, tag_size.y + 5.0)).clamp(Vector2(EDGE, EDGE), room)
	var computer := COMPUTER_SIZE / unit
	if corner.y + tag_size.y > SCREEN_HEIGHT - computer.y:
		corner.x = clampf(corner.x, minf(computer.x, room.x), room.x)
	return corner.round()

func _draw_arrow(corner: Vector2, tag_size: Vector2, tip: Vector2, color: Color) -> void:
	var x := clampf(tip.x, corner.x + 8.0, corner.x + tag_size.x - 8.0)
	for i in 5:
		ink.block(Vector2(x - 4 + i, corner.y + tag_size.y + i), Vector2(9 - i * 2, 1), color)

func _draw_tag(issue: Issue, tip: Vector2, is_dim: bool) -> void:
	var tag_size := Vector2(maxf(TAG_SIZE.x, ink.width(issue.title, 1.5) + 18.0), TAG_SIZE.y)
	var corner := _tag_corner(tip, tag_size)
	var edge := PixelInk.RED
	var title := Color.WHITE
	var time := PixelInk.LIGHT_BLUE
	var gold := PixelInk.GOLD
	if is_dim:
		edge = Color("394c62")
		title = Color("626d83")
		time = Color("394c62")
		gold = Color("8a4a12")
	ink.panel(corner, tag_size, edge, 0.8 if is_dim else 1.0)
	_draw_arrow(corner, tag_size, tip, edge)
	ink.words_centered(issue.title, corner + Vector2(tag_size.x / 2.0, 14), title, 1.5, true)
	ink.words(issue.time_text(), corner + Vector2(8, 27), time)
	var power_width := 9.0 + ink.width("+%d%%" % issue.power, 1.5)
	ink.power(corner + Vector2(tag_size.x - 8.0 - power_width, 27), issue.power, gold)

func _draw_near_tag(issue: Issue, tip: Vector2) -> void:
	var tag_size := Vector2(maxf(NEAR_TAG_SIZE.x, ink.width(issue.how_to, 1.5) + 24.0), NEAR_TAG_SIZE.y)
	var corner := _tag_corner(tip, tag_size)
	ink.panel(corner, tag_size, PixelInk.RED)
	_draw_arrow(corner, tag_size, tip, PixelInk.RED)
	ink.words(issue.title, corner + Vector2(10, 18), Color.WHITE, 2.0, true)
	ink.words(issue.how_to, corner + Vector2(10, 34), PixelInk.LIGHT_BLUE)
	ink.words(issue.time_text(), corner + Vector2(10, 52), PixelInk.LIGHT_BLUE)
	ink.power(corner + Vector2(62, 52), issue.power)
	draw_texture_rect(INTERACT_KEY, Rect2((corner + Vector2(tag_size.x - 37, 30)) * unit, Vector2(32, 32) * unit), false)

func _draw_fix(fix: Dictionary) -> void:
	var alpha := clampf((FIX_LIFE - fix.age) * 3.0, 0.0, 1.0)
	var at := _zone_place(fix.zone) + Vector2(3, 3.0 - minf(fix.age, 0.5) * 16.0)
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

func _draw_power_waits() -> void:
	ink.panel(Vector2(62, 262), Vector2(112, 34), PixelInk.BLUE)
	for i in 5:
		ink.block(Vector2(61 - i, 275 + i), Vector2(1, 9 - i * 2), PixelInk.BLUE)
	ink.block(Vector2(72, 272), Vector2(4, 13), PixelInk.LIGHT_TEAL)
	ink.block(Vector2(79, 272), Vector2(4, 13), PixelInk.LIGHT_TEAL)
	ink.words("Power waits", Vector2(90, 275), Color.WHITE)
	ink.words("until you start", Vector2(90, 288), PixelInk.LIGHT_BLUE, 1.0)

func _draw_result(issue: Issue) -> void:
	var middle := size.x / unit / 2.0
	var at := issue.result_place if issue.result_place.is_finite() else Vector2(middle, 310)
	at = at.clamp(Vector2(80, 20), Vector2(middle * 2.0 - 80.0, SCREEN_HEIGHT - 44.0)).round()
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
	var xp := "+%d XP" % game_manager.xp_for(issue.did_well)
	var power_width := 9.0 + ink.width("+%d%%" % issue.earned_power(), 1.5) + 12.0
	var left := at.x - (power_width + ink.width(xp, 1.5)) / 2.0
	ink.power(Vector2(roundf(left), at.y + 31), issue.earned_power(), power_color, true)
	ink.words(xp, Vector2(roundf(left + power_width), at.y + 31), xp_color, 1.5, true)
