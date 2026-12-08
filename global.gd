extends Node

## Score from the last game, the best score ever and player settings,
## saved between sessions.

const SAVE_PATH := "user://matchit.cfg"

var score := 0
var high_score := 0
## True when the last game beat the previous high score.
var new_high_score := false
## Shows a symbol on each segment and on the circle, so colours aren't needed.
## Titles of the level intro pop-ups the player has already seen.
var seen_intros: Array = []
var colour_blind := false:
	set(value):
		colour_blind = value
		_save()


func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		high_score = int(config.get_value("scores", "high_score", 0))
		colour_blind = bool(config.get_value("settings", "colour_blind", false))
		seen_intros = config.get_value("progress", "seen_intros", [])


## Records a finished game's score and saves it if it's a new best.
func finish_game(final_score: int) -> void:
	score = final_score
	new_high_score = final_score > high_score
	if new_high_score:
		high_score = final_score
		_save()


func _save() -> void:
	var config := ConfigFile.new()
	config.set_value("scores", "high_score", high_score)
	config.set_value("settings", "colour_blind", colour_blind)
	config.set_value("progress", "seen_intros", seen_intros)
	config.save(SAVE_PATH)


## Remembers that an intro pop-up was shown, so it isn't shown again.
func mark_intro_seen(title: String) -> void:
	if title not in seen_intros:
		seen_intros.append(title)
		_save()
