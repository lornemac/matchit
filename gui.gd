extends Control

## Heads-up display: score, lives and the countdown for the current match.

@onready var _score: Label = $VBoxContainer/scoreline/score
@onready var _lives: Label = $VBoxContainer/livesline/lives
@onready var _timer: Label = $VBoxContainer/livesline/timer


func set_score(value: int) -> void:
	_score.text = str(value)


func set_lives(value: int) -> void:
	_lives.text = str(value)


func set_time_left(seconds: float) -> void:
	_timer.text = str(ceili(maxf(seconds, 0.0)))
