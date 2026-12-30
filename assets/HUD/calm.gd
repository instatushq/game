class_name Calm

## A picture without shaking, flashing or colour fringes. It starts on when the computer asks for less motion.

const SAVE: String = "user://calm.cfg"
const ASKS_FOR_LESS := "String(window.matchMedia('(prefers-reduced-motion: reduce)').matches)"

static var is_on: bool = _read(): set = _set_on

static func _read() -> bool:
	var save := ConfigFile.new()
	if save.load(SAVE) == OK:
		return save.get_value("calm", "is_on", false)
	return OS.has_feature("web") and JavaScriptBridge.eval(ASKS_FOR_LESS) == "true"

static func _set_on(on: bool) -> void:
	is_on = on
	var save := ConfigFile.new()
	save.set_value("calm", "is_on", on)
	save.save(SAVE)
