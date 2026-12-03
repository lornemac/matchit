extends Control

## Bottom bar: score, level and remaining lives (shown as dots).

const MAX_LIVES := 5
const DOT_TEXTURE := preload("res://circle_with_border_100_100.png")
const DOT_SIZE := Vector2(20, 20)
const LIFE_COLOUR := Color(1, 0.3, 0.4, 1)
const LOST_COLOUR := Color(1, 1, 1, 0.15)
## Height of the score card, and its gap from the screen edges.
const CARD_HEIGHT := 116.0
const CARD_MARGIN := 12.0

var _dots: Array[TextureRect] = []
var _lives := MAX_LIVES

@onready var _score: Label = $Card/Row/ScoreBox/score
@onready var _level: Label = $Card/Row/LevelBox/level
@onready var _dot_row: HBoxContainer = $Card/Row/LivesBox/dots


func _ready() -> void:
	for i in MAX_LIVES:
		var dot := TextureRect.new()
		dot.texture = DOT_TEXTURE
		dot.custom_minimum_size = DOT_SIZE
		dot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		dot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		dot.pivot_offset = DOT_SIZE / 2.0
		dot.modulate = LIFE_COLOUR
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dot_row.add_child(dot)
		_dots.append(dot)


## Stretches the bar across the screen and sits the card just above
## `bottom_inset` (the part of the screen hidden by a gesture bar or rounded corners).
func fit(screen_size: Vector2, bottom_inset: float) -> void:
	position = Vector2.ZERO
	size = screen_size
	var card: Control = $Card
	card.offset_bottom = -CARD_MARGIN - bottom_inset
	card.offset_top = card.offset_bottom - CARD_HEIGHT


## Where the top of the score card is, in screen coordinates.
func card_top() -> float:
	return size.y + $Card.offset_top


func set_score(value: int) -> void:
	if _score.text != str(value):
		_score.text = str(value)
		_bump(_score)


func set_level(value: int) -> void:
	if _level.text != str(value):
		_level.text = str(value)
		_bump(_level)


func set_lives(value: int) -> void:
	for i in _dots.size():
		var alive := i < value
		var dot := _dots[i]
		if not alive and i < _lives:
			# This life was just lost: pop the dot, then fade it out.
			var tween := create_tween()
			tween.tween_property(dot, "scale", Vector2(1.6, 1.6), 0.08)
			tween.tween_property(dot, "scale", Vector2.ONE, 0.15)
			tween.parallel().tween_property(dot, "modulate", LOST_COLOUR, 0.15)
		elif alive:
			dot.modulate = LIFE_COLOUR
	_lives = value


## Kept so older calls still work; the countdown ring shows the time now.
func set_time_left(_seconds: float) -> void:
	pass


func _bump(label: Label) -> void:
	label.pivot_offset = label.size / 2.0
	var tween := create_tween()
	tween.tween_property(label, "scale", Vector2(1.25, 1.25), 0.07)
	tween.tween_property(label, "scale", Vector2.ONE, 0.12)
