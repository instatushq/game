class_name LaterDownloads extends Node

## Downloads what the main menu doesn't need once the menu is already showing.
## build.sh leaves these files out of index.pck and puts them in PACKS.

signal pack_loaded

const PACKS: Array[String] = ["games.pck", "music.pck"]
const FETCH := "fetch(new URL('%s', document.baseURI)).then(r => r.ok ? r.arrayBuffer() : null).catch(() => null).then(window.onLaterPack)"
const MAX_RETRY_DELAY := 30.0

@export_file("*.tscn") var mini_game_paths: Array[String] = []

var mini_games: Array[PackedScene] = []

var _next_pack: int = 0
var _retry_delay: float = 2.0
var _on_fetched: JavaScriptObject

func _ready() -> void:
	if ResourceLoader.exists(mini_game_paths[0]):
		_load_mini_games()
		return
	_on_fetched = JavaScriptBridge.create_callback(_on_pack_fetched)
	JavaScriptBridge.get_interface("window").onLaterPack = _on_fetched
	_fetch_next_pack()

func are_mini_games_ready() -> bool:
	return mini_games.size() == mini_game_paths.size()

func _fetch_next_pack() -> void:
	JavaScriptBridge.eval(FETCH % PACKS[_next_pack])

func _on_pack_fetched(args: Array) -> void:
	if not _add_pack(args[0]):
		await get_tree().create_timer(_retry_delay).timeout
		_retry_delay = minf(_retry_delay * 2.0, MAX_RETRY_DELAY)
		_fetch_next_pack()
		return
	pack_loaded.emit()
	_next_pack += 1
	if _next_pack < PACKS.size():
		_fetch_next_pack()
	if mini_games.is_empty():
		_load_mini_games()

func _add_pack(buffer: JavaScriptObject) -> bool:
	if buffer == null:
		return false
	var path := "/tmp/" + PACKS[_next_pack]
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(JavaScriptBridge.js_buffer_to_packed_byte_array(buffer))
	file.close()
	return ProjectSettings.load_resource_pack(path, false)

func _load_mini_games() -> void:
	for path in mini_game_paths:
		await get_tree().process_frame
		mini_games.append(load(path))
