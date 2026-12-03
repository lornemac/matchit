extends Node2D

## The gameboard: four coloured segments around a draggable centre circle.
## Drag the circle onto the segment whose colour matches it before time runs out.
## A wrong segment or running out of time costs a life.

const POINTS_PER_MATCH := 10
const POINTS_PER_LEVEL := 100
const START_LIVES := 5
## Seconds allowed for the first match, the fastest it can get, and how much
## quicker each successful match makes the next one.
const START_TIME := 4.0
const MIN_TIME := 1.5
const TIME_STEP := 0.1
## Drops this close to the centre (over the white circle) don't count as a choice.
const DEAD_ZONE_RADIUS := 72.0
const SEGMENT_REVEAL_DELAY := 0.1

var score := 0
var lives := START_LIVES
var level := 1
var time_limit := START_TIME
var countdown := START_TIME

var _busy := false
var _last_whole_second := 0

@onready var _game = get_parent()
@onready var _player = $Player
@onready var _hud = $Control
@onready var _centre: Vector2 = $Player.global_position
@onready var _segments: Array[Polygon2D] = [
	$RightArea/RightAreaPoly,
	$TopArea/TopAreaPoly,
	$BottomArea/BottomAreaPoly,
	$LeftArea/LeftAreaPoly,
]


func _ready() -> void:
	_player.dropped.connect(_on_player_dropped)
	_hud.set_score(score)
	_hud.set_lives(lives)
	_new_round()


func _process(delta: float) -> void:
	if _busy:
		return
	countdown -= delta
	_hud.set_time_left(countdown)
	var whole := ceili(countdown)
	if whole != _last_whole_second:
		_last_whole_second = whole
		if whole > 0:
			$tick.play()
	if countdown <= 0.0:
		_player.cancel_drag()
		_lose_life()


## Shuffles the current colour set onto the segments and gives the circle one of them.
func _new_round() -> void:
	var palette: Dictionary = _game.colour_set(level)
	var colours: Array = palette["colours"]
	var names: Array = palette["names"]
	var order := range(colours.size())
	order.shuffle()
	var target: int = randi() % colours.size()
	_player.set_colour(colours[target], names[target])
	countdown = time_limit
	_last_whole_second = ceili(countdown)
	_hud.set_time_left(countdown)
	# The segments change colour one after another, as in the 2023 version.
	for i in _segments.size():
		var pick: int = order[i]
		_segments[i].color = colours[pick]
		_segments[i].get_node("Label").text = names[pick]
		await get_tree().create_timer(SEGMENT_REVEAL_DELAY).timeout


func _segment_at(global_point: Vector2) -> Polygon2D:
	if global_point.distance_to(_centre) < DEAD_ZONE_RADIUS:
		return null
	for segment in _segments:
		if Geometry2D.is_point_in_polygon(segment.to_local(global_point), segment.polygon):
			return segment
	return null


func _on_player_dropped(global_drop_position: Vector2) -> void:
	if _busy:
		return
	var segment := _segment_at(global_drop_position)
	if segment == null:
		_player.return_home()
	elif segment.color == _player.colour:
		_successful_match()
	else:
		_lose_life()


func _successful_match() -> void:
	_busy = true
	score += POINTS_PER_MATCH
	level = score / POINTS_PER_LEVEL + 1
	time_limit = maxf(MIN_TIME, time_limit - TIME_STEP)
	_hud.set_score(score)
	await _player.play_pop(true)
	await _new_round()
	_busy = false


func _lose_life() -> void:
	_busy = true
	lives -= 1
	_hud.set_lives(lives)
	if lives <= 0:
		Global.score = score
		get_tree().change_scene_to_file.call_deferred("res://Game_Over.tscn")
		return
	$AudioStreamPlayer.play()
	await _player.play_pop(false)
	await _new_round()
	_busy = false
