## Deals the mini games like a shuffled deck, and remembers what is left for the next run.
class_name IssueDeck extends Node

const SAVE: String = "user://deck.cfg"

var _left: Array[int] = []
var _size: int = 0

## The very first run opens with the first mini game in the list.
func open(size: int) -> void:
	_size = size
	var save := ConfigFile.new()
	if save.load(SAVE) == OK and save.get_value("deck", "size", 0) == size:
		_left.assign(save.get_value("deck", "left", []))
		return
	_left = _shuffled()
	_left.erase(0)
	_left.push_front(0)

func deal(left_out: Array[int] = []) -> int:
	var card := _first_free(left_out)
	if card < 0:
		var next := _shuffled().filter(func(index): return index not in _left)
		_left.append_array(next)
		card = _first_free(left_out)
	_left.erase(card)
	_save()
	return card

func _first_free(left_out: Array[int]) -> int:
	for index in _left:
		if index not in left_out:
			return index
	return -1

func _shuffled() -> Array[int]:
	var cards: Array[int] = []
	cards.assign(range(_size))
	cards.shuffle()
	return cards

func _save() -> void:
	var save := ConfigFile.new()
	save.set_value("deck", "size", _size)
	save.set_value("deck", "left", _left)
	save.save(SAVE)
