class_name SharePicture extends Control

## The picture you can send to a friend, 1200 by 630.

const UNIT: float = 2.0
const WIDE: float = 600.0
const TALL: float = 315.0
const MARGIN: float = 44.0
const GROUND: float = 234.0
const PALE := Color("c4ceff")

var time_words: String = ""
var scene := EndingScene.new()

func show_run(words: String, power_log: PackedFloat32Array) -> void:
	time_words = words
	scene.wide = WIDE
	scene.margin = MARGIN
	scene.ground = GROUND
	scene.tower_tall = 46.0
	scene.ship_at = Vector2(WIDE - MARGIN - 36.0, 166)
	scene.ship_size = 0.95
	scene.trail = 88.0
	scene.set_towers(power_log)
	queue_redraw()

func _draw() -> void:
	var ink := PixelInk.new(self, UNIT)
	ink.block(Vector2.ZERO, Vector2(WIDE, TALL), EndingScene.GROUND)
	scene.paint(ink)
	ink.words("I kept the ship up for", Vector2(MARGIN, 57), PALE, 2.0)
	EndingScene.paint_time(ink, time_words, Vector2(MARGIN - 1.0, 122), 8.0)
	ink.words("Can you beat it?", Vector2(MARGIN, 276), Color.WHITE, 2.5)
	ink.words_until("instatus.com/game", Vector2(WIDE - MARGIN, 276), PixelInk.TEAL, 2.5)
