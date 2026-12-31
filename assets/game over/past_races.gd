class_name PastRaces extends Control

## Every finished race with its winner, newest first, under the best scores of all time.

signal race_pointed_at(race: Dictionary)
signal race_opened(race: Dictionary)

@export var row_scene: PackedScene

@onready var rows: VBoxContainer = $List/Rows

var is_empty: bool:
	get: return rows.get_child_count() == 0

func show_races(past: Array, all_time: Array) -> void:
	for row in rows.get_children():
		rows.remove_child(row)
		row.queue_free()
	if not all_time.is_empty():
		_add_row({"month": RaceResults.ALL_TIME, "leaders": all_time}, "All time")
	for race in past:
		_add_row(race, RaceMonth.short_title(race.month))

func point_at(month: String) -> void:
	for row: PastRaceRow in rows.get_children():
		if row.name == month:
			row.grab_focus()
			return

func _add_row(race: Dictionary, title: String) -> void:
	var row: PastRaceRow = row_scene.instantiate()
	row.name = race.month
	row.is_all_time = race.month == RaceResults.ALL_TIME
	rows.add_child(row)
	row.show_race(title, race.leaders[0])
	row.focus_entered.connect(race_pointed_at.emit.bind(race))
	row.pressed.connect(race_opened.emit.bind(race))
