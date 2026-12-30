class_name PastRaceRow extends Button

const QUIET := Color("a4c2cd")
const WHITE := Color("f7f8f8")
const GOLD := Color("ffb547")

@onready var month_label: Label = $Month
@onready var winner_label: Label = $Winner
@onready var score_label: Label = $Score

var is_all_time: bool = false

func _ready() -> void:
	mouse_entered.connect(grab_focus)
	focus_entered.connect(_color_words)
	focus_exited.connect(_color_words)
	_color_words()

func show_race(title: String, winner: Dictionary) -> void:
	month_label.text = title
	winner_label.text = winner.name
	score_label.text = str(int(winner.score))

func _color_words() -> void:
	var is_lit := has_focus()
	month_label.self_modulate = WHITE if is_lit else QUIET
	score_label.self_modulate = WHITE if is_lit else QUIET
	winner_label.self_modulate = GOLD if is_lit or is_all_time else WHITE
