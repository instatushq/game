class_name SharePicture extends Control

## The picture you can send to a friend, 1200 by 630.

const UNIT: float = 2.0
const WIDE: float = 600.0
const TALL: float = 315.0
const MARGIN: float = 44.0
const GROUND: float = 234.0
const SUN: float = 454.0

const SKY_TOP: float = 42.0
const SKY_BLOCK: float = 20.0
const SKY_GROUND: float = 246.0

var seconds: int = 0
var scene := EndingScene.new()
var sky: SkyScene

func show_run(up_for: int) -> void:
	seconds = up_for
	scene.wide = WIDE
	scene.ground = GROUND
	scene.sun_x = SUN
	scene.quiet = Rect2(0, 0, SUN - EndingScene.RADIUS, 134)
	scene.lay_out()
	queue_redraw()

func show_place(place: int, up_for: int) -> void:
	seconds = up_for
	sky = SkyScene.new(place)
	sky.wide = WIDE
	sky.ground = SKY_GROUND
	sky.margin = MARGIN
	sky.top = SKY_TOP
	sky.most_block = SKY_BLOCK
	sky.lay_out()
	sky.skip()
	queue_redraw()

func _draw() -> void:
	var ink := PixelInk.new(self, UNIT)
	if sky != null:
		_draw_place(ink)
		return
	scene.paint(ink, TALL)
	ink.words("I kept the ship up for", Vector2(MARGIN, 57), Color.WHITE, 2.0)
	RunTime.paint(ink, RunTime.words_of(seconds), Vector2(MARGIN - 1.0, 128), 8.0, SUN - EndingScene.RADIUS - MARGIN, PixelInk.GOLD)
	ink.words("Can you beat it?", Vector2(MARGIN, 281), Color.WHITE, 2.5)
	ink.words_until("instatus.com/game", Vector2(WIDE - MARGIN, 281), PixelInk.TEAL, 2.5)

func _draw_place(ink: PixelInk) -> void:
	sky.paint(ink, TALL)
	var words := "Place in %s" % RaceMonth.name_of(RaceMonth.current())
	ink.words(words, Vector2(MARGIN, 216), Color.WHITE, 2.5)
	ink.words(RunTime.words_of(seconds), Vector2(MARGIN + ink.width(words, 2.5) + 18.0, 216), PixelInk.GOLD, 2.5)
	ink.words("Can you beat me?", Vector2(MARGIN, 289), Color.WHITE, 2.5)
	ink.words_until("instatus.com/game", Vector2(WIDE - MARGIN, 289), PixelInk.TEAL, 2.5)
