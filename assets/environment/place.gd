class_name Place extends Object

## A painted place behind a game. The pictures are wider than most windows, so the view can drift
## through them and wide windows still have something to show.

const MIDDLE: float = 332.0
const LEFT: float = 168.0
const NEAR_SPEED: float = 0.028
const SHARES: Array[float] = [0.12, 0.4, 1.0]
const EASY_SHARE: float = 0.8
const MOTES: int = 16

## The sky, the far things and the near ones all move with you, each slower than the one in front.
static func draw(canvas: CanvasItem, view: Vector2, layers: Array[Texture2D], travelled: float = 0.0, speed: float = NEAR_SPEED) -> void:
	var near := layers[-1]
	if layers.size() == 1:
		draw_layer(canvas, view, near, LEFT + MIDDLE - view.x / 2.0)
		return
	var start := clampf(near.get_width() - view.x, 0.0, LEFT)
	var drift := drift_within(maxf(0.0, near.get_width() - view.x - start), travelled * speed)
	for i in layers.size():
		var share: float = SHARES[i - layers.size()]
		draw_layer(canvas, view, layers[i], minf(start + drift * share, maxf(start, layers[i].get_width() - view.x)))

## Slows down only near the end of the picture, so its edge never comes into view.
static func drift_within(room: float, drift: float) -> float:
	var easy := room * EASY_SHARE
	if drift <= easy or room <= 0.0:
		return clampf(drift, 0.0, maxf(0.0, room))
	var rest := room - easy
	return easy + rest * (1.0 - exp((easy - drift) / rest))

static func draw_layer(canvas: CanvasItem, view: Vector2, picture: Texture2D, from: float, top: float = 0.0) -> void:
	var left := -roundf(from)
	var tall := float(picture.get_height())
	var wide := float(picture.get_width())
	canvas.draw_texture(picture, Vector2(left, top))
	if left > 0.0:
		canvas.draw_texture_rect_region(picture, Rect2(0, top, -left, tall), Rect2(0, 0, left, tall))
	var right := left + wide
	if right < view.x:
		canvas.draw_texture_rect_region(picture, Rect2(right, top, right - view.x, tall), Rect2(wide - (view.x - right), 0, view.x - right, tall))

static func draw_motes(canvas: CanvasItem, view: Vector2, clock: float, travelled: float, color: Color, wind: Vector2) -> void:
	for i in MOTES:
		var depth := 0.4 + 0.6 * fposmod(i * 0.618, 1.0)
		var sway := sin(clock * (0.5 + depth) + i * 2.4) * 7.0
		var at := Vector2(
			fposmod(i * 137.5 + (clock * wind.x - travelled * 0.1) * depth + sway, view.x),
			fposmod(i * 91.7 + clock * wind.y * depth, view.y)
		).floor()
		var shown := (0.35 + 0.35 * sin(clock * 1.3 + i * 1.7)) * depth
		canvas.draw_rect(Rect2(at, Vector2.ONE * (2.0 if depth > 0.75 else 1.0)), Color(color, maxf(0.0, shown)))
