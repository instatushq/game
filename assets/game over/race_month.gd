class_name RaceMonth

## Months are written as "2026-12", in UTC like the server's, so a race ends at the same moment for everyone.

const NAMES: Array[String] = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
const DAY: int = 86400

static func current() -> String:
	return Time.get_date_string_from_system(true).left(7)

static func days_left() -> int:
	var today := Time.get_date_dict_from_system(true)
	var next_month := {"year": today.year + today.month / 12, "month": today.month % 12 + 1, "day": 1}
	var seconds := Time.get_unix_time_from_datetime_dict(next_month) - Time.get_unix_time_from_system()
	return ceili(seconds / DAY)

static func title(month: String) -> String:
	return "%s %s" % [_name_of(month), month.left(4)]

static func short_title(month: String) -> String:
	return "%s %s" % [_name_of(month).left(3), month.left(4)]

static func _name_of(month: String) -> String:
	return NAMES[int(month.right(2)) - 1]
