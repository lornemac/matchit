extends Node2D

## The list of levels. Each entry is a ColourSet file from res://levels/sets/.
## Select this node in Game.tscn to add, remove or reorder levels in the
## Inspector; double-click a set there to edit its colours, names, symbols and
## movement.
@export var colour_sets: Array[ColourSet] = []

const DEFAULT_SYMBOLS := [
	preload("res://levels/symbols/heart.svg"),
	preload("res://levels/symbols/club.svg"),
	preload("res://levels/symbols/diamond.svg"),
	preload("res://levels/symbols/spade.svg"),
]


## Returns the colour set for a level (1-based). Past the last set, a random
## set is picked each round, as in the 2023 version.
func colour_set(level: int) -> ColourSet:
	var i := level - 1
	if i >= colour_sets.size():
		i = randi() % colour_sets.size()
	return colour_sets[i]


## The symbol for one colour of a set, falling back to card suits.
func symbol_for(colour_set_: ColourSet, index: int) -> Texture2D:
	if index < colour_set_.symbols.size() and colour_set_.symbols[index]:
		return colour_set_.symbols[index]
	return DEFAULT_SYMBOLS[index % DEFAULT_SYMBOLS.size()]
