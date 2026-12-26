extends CanvasLayer

## Draws the world a second time at pixel art size, blurs only its bright colours and lays that light under the HUD.

const SCREEN_HEIGHT: float = 373.0

@onready var picture: SubViewport = $Picture
@onready var bright: ColorRect = $Picture/Bright/Rect
@onready var spread: ColorRect = $Picture/Spread/Rect
@onready var light: ColorRect = $Light

func _ready() -> void:
	picture.world_2d = get_viewport().world_2d
	light.material.set_shader_parameter("glow", picture.get_texture())

func _process(_delta: float) -> void:
	var screen := get_viewport().get_visible_rect().size
	var zoom := SCREEN_HEIGHT / screen.y
	var size := (screen * zoom).ceil()
	light.size = size / zoom
	if picture.size != Vector2i(size):
		picture.size = Vector2i(size)
		bright.size = size
		spread.size = size
	picture.canvas_transform = Transform2D.IDENTITY.scaled(Vector2(zoom, zoom)) * get_viewport().canvas_transform
