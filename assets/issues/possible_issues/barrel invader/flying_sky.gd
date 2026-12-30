class_name FlyingSky extends DrawnSky

## You fly up past the clouds, so they slide down. The nearer ones slide faster and each picture repeats.

@export var clouds: Array[Texture2D] = []
@export var cloud_speeds: Array[float] = []

func _paint(view: Vector2) -> void:
	var from := Place.LEFT + Place.MIDDLE - view.x / 2.0
	Place.draw_layer(self, view, place, from)
	for i in clouds.size():
		var tall := float(clouds[i].get_height())
		var top := roundf(fposmod(clock * cloud_speeds[i], tall))
		Place.draw_layer(self, view, clouds[i], from, top)
		Place.draw_layer(self, view, clouds[i], from, top - tall)
