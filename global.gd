extends Node

## Scores, settings and progress, saved between sessions.

const SAVE_PATH := "user://matchit.cfg"
## How many entries each difficulty's scoreboard keeps.
const SCOREBOARD_SIZE := 8
const DIFFICULTIES := ["easy", "normal", "hard"]

## How each difficulty plays. Easy keeps the gentler speeds from before;
## Hard turns the board from level 1 and brings the barrier in at level 5.
##   time_decay: share of the time above the minimum kept after each match
##   spin_scale: multiplies each colour set's segment and barrier speeds
##   min_spin: segments always turn at least this fast (degrees a second)
##   barrier_from_level: the barrier appears from this level, whatever the set says
const DIFFICULTY_SETTINGS := {
	"easy": {"time_decay": 0.97, "spin_scale": 0.5, "min_spin": 0.0, "barrier_from_level": 0},
	"normal": {"time_decay": 0.94, "spin_scale": 1.0, "min_spin": 0.0, "barrier_from_level": 0},
	"hard": {"time_decay": 0.92, "spin_scale": 1.2, "min_spin": 18.0, "barrier_from_level": 5},
}

var score := 0
## The scoreboard position the last game earned (0 = top), or -1 if none.
var last_rank := -1
## The best score on the current difficulty.
var high_score: int:
	get:
		var board := scoreboard()
		return int(board[0]["score"]) if board else 0
## True when the last game beat the previous best on its difficulty.
var new_high_score := false
## Top scores per difficulty: {"easy": [{"initials": "ABC", "score": 120}, ...], ...}
var scores := {"easy": [], "normal": [], "hard": []}
## The initials typed last time, offered again to save time.
var last_initials := "AAA"
## Titles of the level intro pop-ups the player has already seen.
var seen_intros: Array = []
## Shows a symbol on each segment and on the circle, so colours aren't needed.
var colour_blind := false:
	set(value):
		colour_blind = value
		_save()
var difficulty := "normal":
	set(value):
		difficulty = value if value in DIFFICULTIES else "normal"
		_save()

var _loading := false


func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	_loading = true
	colour_blind = bool(config.get_value("settings", "colour_blind", false))
	difficulty = str(config.get_value("settings", "difficulty", "normal"))
	seen_intros = config.get_value("progress", "seen_intros", [])
	last_initials = str(config.get_value("scores", "last_initials", "AAA"))
	var saved = config.get_value("scores", "boards", {})
	if saved is Dictionary:
		for key in DIFFICULTIES:
			if saved.has(key):
				scores[key] = saved[key]
	# Carry an old single best score over as a Normal entry.
	var old_best := int(config.get_value("scores", "high_score", 0))
	if old_best > 0 and scores["normal"].is_empty():
		scores["normal"] = [{"initials": "???", "score": old_best}]
	_loading = false


func settings() -> Dictionary:
	return DIFFICULTY_SETTINGS[difficulty]


func scoreboard(which: String = "") -> Array:
	return scores[which if which != "" else difficulty]


## Where a score would land on the current scoreboard, or -1 if it misses out.
func rank_for(value: int) -> int:
	if value <= 0:
		return -1
	var board := scoreboard()
	for i in board.size():
		if value > int(board[i]["score"]):
			return i
	return board.size() if board.size() < SCOREBOARD_SIZE else -1


## Records a finished game's score; initials are added later with add_entry().
func finish_game(final_score: int) -> void:
	score = final_score
	new_high_score = final_score > high_score
	last_rank = rank_for(final_score)


## Puts the last game on the scoreboard under these initials.
func add_entry(initials: String) -> void:
	if last_rank < 0:
		return
	last_initials = initials
	var board := scoreboard()
	board.insert(last_rank, {"initials": initials, "score": score})
	while board.size() > SCOREBOARD_SIZE:
		board.pop_back()
	_save()


## Remembers that an intro pop-up was shown, so it isn't shown again.
func mark_intro_seen(title: String) -> void:
	if title not in seen_intros:
		seen_intros.append(title)
		_save()


func _save() -> void:
	if _loading:
		return
	var config := ConfigFile.new()
	config.set_value("scores", "boards", scores)
	config.set_value("scores", "last_initials", last_initials)
	config.set_value("settings", "colour_blind", colour_blind)
	config.set_value("settings", "difficulty", difficulty)
	config.set_value("progress", "seen_intros", seen_intros)
	config.save(SAVE_PATH)
