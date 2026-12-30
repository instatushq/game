## Remembers the best round of every mini game on this device.
class_name BestRounds

const SAVE: String = "user://best_rounds.cfg"

## True when this round beats an earlier one.
static func record(title: String, xp: int) -> bool:
	var save := ConfigFile.new()
	save.load(SAVE)
	var best: int = save.get_value("rounds", title, 0)
	if xp <= best:
		return false
	save.set_value("rounds", title, xp)
	save.save(SAVE)
	return best > 0
