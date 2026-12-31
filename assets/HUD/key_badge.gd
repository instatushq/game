class_name KeyBadge extends HBoxContainer

## The keys you can use right now. Q, Esc and the sound can also be tapped.

signal tapped(key: StringName)

const KEYS := preload("res://assets/HUD/keys.png")
const TALL: float = 18.0
const ZOOM: float = 2.4
const PLACES := {
	&"e": Rect2(0, 0, 18, TALL),
	&"q": Rect2(19, 0, 18, TALL),
	&"wasd": Rect2(38, 0, 46, TALL),
	&"mouse": Rect2(85, 0, 21, TALL),
	&"sound": Rect2(107, 0, 22, TALL),
	&"muted": Rect2(130, 0, 22, TALL),
	&"esc": Rect2(154, 0, 36, TALL),
}
const TAPPABLE: Array[StringName] = [&"q", &"esc", &"sound"]

var is_muted: bool = false: set = _set_muted
var _sound: TextureButton

func show_keys(names: Array[StringName]) -> void:
	for key in get_children():
		key.queue_free()
	for key in names:
		add_child(_make_button(key) if key in TAPPABLE else _make_picture(key))
	_set_muted(is_muted)

func _make_button(key: StringName) -> TextureButton:
	var button := TextureButton.new()
	button.texture_normal = _picture_of(key)
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(tapped.emit.bind(key))
	if key == &"sound":
		_sound = button
	return _sized(button, key)

func _make_picture(key: StringName) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = _picture_of(key)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return _sized(picture, key)

func _sized(item: Control, key: StringName) -> Control:
	item.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	item.custom_minimum_size = PLACES[key].size * ZOOM
	return item

func _picture_of(key: StringName) -> AtlasTexture:
	var picture := AtlasTexture.new()
	picture.atlas = KEYS
	picture.region = PLACES[key]
	return picture

func _set_muted(muted: bool) -> void:
	is_muted = muted
	if _sound:
		_sound.texture_normal = _picture_of(&"muted" if muted else &"sound")
