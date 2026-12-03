extends Node2D

## Colour sets used by the gameboard. Each set has four colours and a matching
## list of names; the board moves on to the next set every level.

@export var ColourRGBArray: Array = [
	[Color(0.8, 0, 0, 1), Color(0, 0.7, 0.3, 1), Color(1, 0.8, 0.01, 1), Color(0.16, 0.38, 1, 1)],
	[Color(0.188235, 0.376471, 0.223529, 1), Color(0.145098, 0.145098, 0.305882, 1), Color(0.498039, 0.262745, 0.207843, 1), Color(0.447059, 0.462745, 0.168627, 1)],
	[Color(0.941176, 0.0745098, 0.905882, 1), Color(0.0392157, 0.972549, 0.439216, 1), Color(0.0117647, 0.721569, 1, 1), Color(1, 0.0196078, 0.364706, 1)],
	[Color(0.941176, 0.67451, 0.0352941, 1), Color(0.560784, 0.435294, 0.0980392, 1), Color(0.917647, 0.54902, 0.113725, 1), Color(1, 0.305882, 0, 1)],
	[Color(0.847059, 0.847059, 0.847059, 1), Color(0.576471, 0.576471, 0.576471, 1), Color(0.360784, 0.360784, 0.356863, 1), Color(0.227451, 0.227451, 0.227451, 1)],
	[Color(0.960784, 0.839216, 0.752941, 1), Color(1, 0.545098, 0.447059, 1), Color(0.0235294, 0.227451, 0.305882, 1), Color(0.254902, 0.501961, 0.419608, 1)],
	[Color(1, 1, 0.615686, 1), Color(0.745098, 0.921569, 0.623529, 1), Color(0.47451, 0.741176, 0.560784, 1), Color(0, 0.639216, 0.533333, 1)],
	[Color(0.282353, 0.509804, 0.733333, 1), Color(0.886275, 0.917647, 0.945098, 1), Color(0.298039, 0.337255, 0.541176, 1), Color(0.921569, 0.913725, 0.968627, 1)],
]

@export var ColourNamesArray: Array = [
	["red", "green", "yellow", "blue"],
	["Olive", "Navy", "Broon", "Vomit"],
	["purple", "green", "blooo", "pink"],
	["orunge", "owrange", "orange", "oorunge"],
	["Grey", "Gray", "Geah", "Grei"],
	["Tan", "Peach", "Stormy!", "Grass"],
	["yella", "grn", "green", "grin"],
	["blu", "wht", "blough", "blite"],
]


## Returns the colour set for a level (1-based). Past the last set, a random
## set is picked each round, as in the 2023 version.
func colour_set(level: int) -> Dictionary:
	var i := level - 1
	if i >= ColourRGBArray.size():
		i = randi() % ColourRGBArray.size()
	return {"colours": ColourRGBArray[i], "names": ColourNamesArray[i]}
