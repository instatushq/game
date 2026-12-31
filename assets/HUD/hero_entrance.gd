class_name HeroEntrance

## The astronaut stands big on the screen, takes off just before "2", and gets into the game's own move on the way.
## The mini games load after the ship, so nothing here may be preloaded from them.

const IDLE := preload("res://assets/astronaut/sprites/idle anim.png")
const FLYING := preload("res://assets/astronaut/sprites/mid flight.png")
const MOVES: String = "res://assets/issues/possible_issues/shared/sprites/astronaut_moves.png"
const CELL := Vector2(118, 91)
const OFFSET := Vector2(-31, -36)
const MOVE_CELL := Vector2(84, 84)
const MOVE_OFFSET := Vector2(-45, -35)
const MOVE_ROWS := {"swing": 0, "dash": 1, "pull": 2, "magnet": 3, "surf": 4, "win": 6, "up": 7, "down": 8}
const FLYING_FRAME: int = 5

## The moves of each game: when it begins, how far from the straight way, the pose and the lean.
const FLIGHTS := {
	"meteor-dash": [[0.0, Vector2.ZERO, "idle", 0.0], [0.1, Vector2(-14, 14), "idle", -0.12], [0.24, Vector2(-44, -40), "up", -0.3], [0.44, Vector2(-104, -30), "dash", 0.0], [0.64, Vector2(-110, 34), "down", 0.0], [0.8, Vector2(-40, 20), "dash", 0.0], [0.93, Vector2.ZERO, "idle", 0.0]],
	"whack-a-mole": [[0.0, Vector2.ZERO, "idle", 0.0], [0.1, Vector2(0, 16), "idle", 0.0], [0.22, Vector2(-10, -56), "up", 0.1], [0.44, Vector2(-6, -124), "dash", 0.25], [0.62, Vector2(4, -124), "down", 0.0], [0.72, Vector2(6, -104), "down", 0.0], [0.92, Vector2(1, 52), "down", 0.0], [1.0, Vector2(0, 70), "down", 0.0]],
	"tempest": [[0.0, Vector2.ZERO, "idle", 0.0], [0.1, Vector2(-8, 14), "idle", -0.1], [0.24, Vector2(20, -60), "up", 0.2], [0.5, Vector2(20, -100), "dash", 0.25], [0.7, Vector2(6, -66), "down", 0.0], [1.0, Vector2.ZERO, "down", 0.0]],
	"barrel-invader": [[0.0, Vector2.ZERO, "idle", 0.0], [0.1, Vector2(0, 14), "idle", 0.0], [0.24, Vector2(-30, -50), "up", -0.2], [0.5, Vector2(-40, -96), "win", 0.0], [0.7, Vector2(-10, -60), "down", 0.0], [1.0, Vector2.ZERO, "down", 0.0]],
	"soft-landing": [[0.0, Vector2.ZERO, "idle", 0.0], [0.1, Vector2(6, 12), "idle", 0.1], [0.24, Vector2(16, -60), "surf", -0.1], [0.5, Vector2(10, -110), "up", 0.0], [0.7, Vector2(0, -66), "down", 0.0], [1.0, Vector2.ZERO, "down", 0.0]],
	"satellite-swing": [[0.0, Vector2.ZERO, "idle", 0.0], [0.1, Vector2(10, 16), "idle", 0.1], [0.24, Vector2(-26, -40), "up", -0.25], [0.5, Vector2(-54, -66), "swing", -0.35], [0.7, Vector2(-14, 16), "swing", 0.4], [0.86, Vector2(14, -6), "swing", -0.2], [1.0, Vector2.ZERO, "swing", 0.0]],
	"fuel-loop": [[0.0, Vector2.ZERO, "idle", 0.0], [0.12, Vector2(0, 14), "idle", 0.0], [0.26, Vector2(-64, 30), "fly", 0.2], [0.4, Vector2(-126, -30), "fly", -0.4], [0.54, Vector2(-96, -96), "fly", 0.3], [0.68, Vector2(-40, -70), "fly", 0.4], [0.84, Vector2(-14, 10), "fly", 0.2], [0.94, Vector2.ZERO, "idle", 0.0]],
	"orbit-hop": [[0.0, Vector2.ZERO, "idle", 0.0], [0.1, Vector2(0, 18), "idle", 0.0], [0.24, Vector2(-10, -40), "up", -0.1], [0.5, Vector2(-14, -64), "win", -0.2], [0.72, Vector2(0, -40), "surf", 0.0], [0.86, Vector2(0, 4), "surf", 0.0], [0.93, Vector2(0, -10), "surf", 0.0], [1.0, Vector2.ZERO, "surf", 0.0]],
	"cargo-train": [[0.0, Vector2.ZERO, "idle", 0.0], [0.1, Vector2(16, 6), "idle", 0.12], [0.24, Vector2(-40, 20), "dash", -0.1], [0.5, Vector2(-70, 0), "up", 0.3], [0.68, Vector2(-24, -8), "pull", 0.0], [1.0, Vector2.ZERO, "pull", 0.0]],
	"magnet-walk": [[0.0, Vector2.ZERO, "idle", 0.0], [0.1, Vector2(0, 12), "idle", 0.0], [0.24, Vector2(0, -60), "win", 0.0], [0.5, Vector2(-10, -110), "magnet", 0.25], [0.74, Vector2(0, -96), "magnet", -0.1], [0.88, Vector2.ZERO, "magnet", 0.0], [1.0, Vector2.ZERO, "magnet", 0.0]],
	"beat-shield": [[0.0, Vector2.ZERO, "idle", 0.0], [0.1, Vector2(0, 14), "idle", 0.0], [0.22, Vector2(-34, -30), "win", -0.2], [0.4, Vector2(30, 6), "surf", 0.15], [0.58, Vector2(-26, -26), "win", -0.15], [0.76, Vector2(18, 4), "surf", 0.1], [0.9, Vector2.ZERO, "idle", 0.0]],
}
const PLAIN_FLIGHT := [[0.0, Vector2.ZERO, "idle", 0.0], [0.2, Vector2(0, -40), "fly", 0.0], [0.92, Vector2.ZERO, "idle", 0.0]]

const BIG: float = 3.0
const BIG_ON_NARROW: float = 2.0
const NARROW: float = 420.0
const NARROW_SWAY: float = 0.4
const RISE_TIME: float = 0.5
const RISE: float = 260.0
const TAKES_OFF: float = 0.12
const SQUASH: float = 0.12
const SQUASH_TIME: float = 0.05
const DIVES_FROM: float = 0.7
const GHOSTS: int = 3
const GHOST_STEP: float = 0.022
const SHADE := Color("070918")
const SHADE_STRENGTH: float = 0.5
const HOW_FADES: float = 0.07
const HOW_MARGIN: float = 16.0
const NARROW_LEFT: float = 72.0
const LEAST_LEFT: float = 24.0
const LINE_TALL: float = 11.0
const COUNT_ZOOM: float = 8.0
const COUNT_HOPS: Array[float] = [2.0, 1.0]
const HOP_TIME: float = 0.07

static func draw(signs: Signs, issue: Issue) -> void:
	var view := Vector2(signs.size.x / signs.unit, Signs.SCREEN_HEIGHT)
	var is_narrow := view.x < NARROW
	var part := issue.hero_arrived
	signs.ink.block(Vector2.ZERO, view, Color(SHADE, SHADE_STRENGTH * (1.0 - smoothstep(0.35, 0.95, part))))
	_draw_flight(signs, issue, view, is_narrow)
	if not issue.is_waiting:
		return
	_draw_how(signs, issue, view, is_narrow, clampf((1.0 - part) / HOW_FADES, 0.0, 1.0))

## The count, what to do, and which button does it.
static func _draw_how(signs: Signs, issue: Issue, view: Vector2, is_narrow: bool, alpha: float) -> void:
	var at := Vector2(_narrow_left(signs, issue, view), 250) if is_narrow else Vector2(roundf(view.x / 2.0) + 66.0, 158)
	var zoom := 1.5 if is_narrow else 2.0
	_draw_count(signs, issue.starts_in, at, alpha)
	for row in signs.ink.rows_of(issue.how_to, view.x - at.x - HOW_MARGIN, zoom):
		at.y += LINE_TALL * zoom
		signs.ink.words(row, at, Color(Color.WHITE, alpha), zoom, true)
	signs.hint(at + Vector2(0, 13), issue.how_rows, issue.how_mouse, alpha, false)

## Moves left on phones, where the rows would run off the screen.
static func _narrow_left(signs: Signs, issue: Issue, view: Vector2) -> float:
	if issue.how_rows.is_empty():
		return NARROW_LEFT
	return clampf(view.x - signs.hint_width(issue.how_rows) - Signs.EDGE, LEAST_LEFT, NARROW_LEFT)

static func _draw_flight(signs: Signs, issue: Issue, view: Vector2, is_narrow: bool) -> void:
	var big := BIG_ON_NARROW if is_narrow else BIG
	var stand := Vector2(view.x / 2.0 - (0.0 if is_narrow else 84.0), 118.0 if is_narrow else 184.0)
	var risen := 1.0 - pow(1.0 - clampf((Issue.START_TIME - issue.starts_in) / RISE_TIME, 0.0, 1.0), 3.0)
	stand.y += (1.0 - risen) * RISE
	var goal := issue.hero_place if issue.hero_place.is_finite() else stand
	var flight: Array = FLIGHTS.get(issue.track, PLAIN_FLIGHT)
	var sway := NARROW_SWAY if is_narrow else 1.0
	var part := issue.hero_arrived
	for i in range(GHOSTS, -1, -1):
		var then := part - i * GHOST_STEP
		if i > 0 and then < TAKES_OFF:
			continue
		var alpha := 1.0 if i == 0 else 0.22 - 0.05 * i
		var at := _place(flight, stand, goal, then, sway)
		var way := _place(flight, stand, goal, then + 0.02, sway).x - _place(flight, stand, goal, then - 0.02, sway).x
		var faces_left := way < -1.5 and then > TAKES_OFF and then < 0.9
		var hole_edge := issue.hero_hole_edge if then > DIVES_FROM else INF
		_draw_pose(signs, flight, then, at, hole_edge, lerpf(big, issue.hero_zoom, smoothstep(TAKES_OFF, 0.96, then)), faces_left, issue.starts_in, alpha)

static func _place(flight: Array, stand: Vector2, goal: Vector2, part: float, sway: float) -> Vector2:
	return stand.lerp(goal, smoothstep(TAKES_OFF, 1.0, part)) + _between(flight, part, 1) * Vector2(sway, 1.0)

static func _index_at(flight: Array, part: float) -> int:
	var index := 0
	while index < flight.size() - 1 and flight[index + 1][0] <= part:
		index += 1
	return index

## A soft curve through the keys, so the way and the lean never jump.
static func _between(flight: Array, part: float, column: int) -> Variant:
	var index := _index_at(flight, part)
	var last := flight.size() - 1
	if index == last:
		return flight[last][column]
	var from: Array = flight[index]
	var to: Array = flight[index + 1]
	var share := clampf((part - from[0]) / (to[0] - from[0]), 0.0, 1.0)
	return _curve(flight[maxi(index - 1, 0)][column], from[column], to[column], flight[mini(index + 2, last)][column], share)

static func _curve(before: Variant, from: Variant, to: Variant, after: Variant, share: float) -> Variant:
	if from is Vector2:
		return from.cubic_interpolate(to, before, after, share)
	return cubic_interpolate(from, to, before, after, share)

static func _draw_pose(signs: Signs, flight: Array, part: float, at: Vector2, hole_edge: float, zoom: float, faces_left: bool, clock: float, alpha: float) -> void:
	var key: Array = flight[_index_at(flight, part)]
	var lean: float = _between(flight, part, 3)
	var squash: float = SQUASH * maxf(0.0, 1.0 - (part - key[0]) / SQUASH_TIME) if key[0] > 0.0 else 0.0
	var stretch := Vector2(-1.0 - squash if faces_left else 1.0 + squash, 1.0 - squash)
	signs.draw_set_transform(at * signs.unit, -lean if faces_left else lean, stretch * zoom * signs.unit)
	var tint := Color(1, 1, 1, alpha)
	match key[2]:
		"idle":
			signs.draw_texture_rect_region(IDLE, Rect2(OFFSET, CELL), Rect2(Vector2((int(clock * 6.0) % 7) * CELL.x, 0), CELL), tint)
		"fly":
			signs.draw_texture_rect_region(FLYING, Rect2(OFFSET, CELL), Rect2(Vector2(FLYING_FRAME * CELL.x, 0), CELL), tint)
		_:
			var cell := Vector2(int(clock * 8.0) % 4, MOVE_ROWS[key[2]]) * MOVE_CELL
			var shown := Vector2(MOVE_CELL.x, clampf(roundf((hole_edge - at.y) / (zoom * stretch.y) - MOVE_OFFSET.y), 0.0, MOVE_CELL.y))
			signs.draw_texture_rect_region(load(MOVES), Rect2(MOVE_OFFSET, shown), Rect2(cell, shown), tint)
	signs.draw_set_transform(Vector2.ZERO)

## Every new number starts a little bigger.
static func _draw_count(signs: Signs, starts_in: float, at: Vector2, alpha: float) -> void:
	var count := ceili(starts_in)
	var hop := int((count - starts_in) / HOP_TIME)
	var zoom := COUNT_ZOOM + (COUNT_HOPS[hop] if hop < COUNT_HOPS.size() else 0.0)
	signs.ink.words(str(count), at, Color(PixelInk.GOLD, alpha), zoom, true)
