extends Node

## Score from the last game, and the best score ever, saved between sessions.

const SAVE_PATH := "user://matchit.cfg"

var score := 0
var high_score := 0
## True when the last game beat the previous high score.
var new_high_score := false


func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		high_score = int(config.get_value("scores", "high_score", 0))


## Records a finished game's score and saves it if it's a new best.
func finish_game(final_score: int) -> void:
	score = final_score
	new_high_score = final_score > high_score
	if new_high_score:
		high_score = final_score
		var config := ConfigFile.new()
		config.set_value("scores", "high_score", high_score)
		config.save(SAVE_PATH)
