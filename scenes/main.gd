extends Node2D

## The gameboard: four coloured segments around a draggable centre circle.
## Drag the circle onto the segment whose colour matches it before time runs out.
## A wrong segment or running out of time costs a life.

const POINTS_PER_MATCH := 10
const POINTS_PER_LEVEL := 100
const START_LIVES := 5
## Time allowed per match. It starts at START_TIME and eases towards MIN_TIME:
## each match keeps TIME_DECAY of the time above the minimum, so it speeds up
## quickly at first and then levels off (about 2.9s after 20 matches, 2s after 50).
const START_TIME := 4.0
const MIN_TIME := 1.5
const TIME_DECAY := 0.97
## Drops this close to the centre (over the white circle) don't count as a choice.
const DEAD_ZONE_RADIUS := 72.0
const SEGMENT_REVEAL_DELAY := 0.1
const HOVER_BRIGHTNESS := 1.25

const FONT := preload("res://Modak-Regular.ttf")

var score := 0
var lives := START_LIVES
var level := 1
var matches := 0
var time_limit := START_TIME
var countdown := START_TIME

var _busy := false
var _last_whole_second := 0
var _hovered: Polygon2D = null

@onready var _game = get_parent()
@onready var _player = $Player
@onready var _hud = $Control
@onready var _ring = $CountdownRing
@onready var _centre: Vector2 = $Player.global_position
@onready var _segments: Array[Polygon2D] = [
	$RightArea/RightAreaPoly,
	$TopArea/TopAreaPoly,
	$BottomArea/BottomAreaPoly,
	$LeftArea/LeftAreaPoly,
]


func _ready() -> void:
	_player.dropped.connect(_on_player_dropped)
	_player.drag_moved.connect(_on_player_drag_moved)
	_hud.set_score(score)
	_hud.set_lives(lives)
	_new_round()


func _process(delta: float) -> void:
	if _busy:
		return
	countdown -= delta
	_hud.set_time_left(countdown)
	_ring.fraction = countdown / time_limit
	var whole := ceili(countdown)
	if whole != _last_whole_second:
		_last_whole_second = whole
		if whole > 0:
			$tick.play()
	if countdown <= 0.0:
		_player.cancel_drag()
		_set_hovered(null)
		_lose_life(null)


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
	_ring.fraction = 1.0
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


func _on_player_drag_moved(global_position_now: Vector2) -> void:
	_set_hovered(_segment_at(global_position_now))


## Brightens the segment under the circle while it's being dragged.
func _set_hovered(segment: Polygon2D) -> void:
	if segment == _hovered:
		return
	if _hovered:
		_hovered.modulate = Color.WHITE
	_hovered = segment
	if _hovered:
		_hovered.modulate = Color(HOVER_BRIGHTNESS, HOVER_BRIGHTNESS, HOVER_BRIGHTNESS)


func _on_player_dropped(global_drop_position: Vector2) -> void:
	_set_hovered(null)
	if _busy:
		_player.return_home()
		return
	var segment := _segment_at(global_drop_position)
	if segment == null:
		_player.return_home()
	elif segment.color == _player.colour:
		_successful_match(segment, global_drop_position)
	else:
		_lose_life(segment)


func _successful_match(segment: Polygon2D, at: Vector2) -> void:
	_busy = true
	score += POINTS_PER_MATCH
	matches += 1
	time_limit = MIN_TIME + (START_TIME - MIN_TIME) * pow(TIME_DECAY, matches)
	var new_level := score / POINTS_PER_LEVEL + 1
	_hud.set_score(score)
	_flash(segment, Color(1.8, 1.8, 1.8))
	_float_text("+%d" % POINTS_PER_MATCH, at, Color(0.1, 0.86, 0.58))
	await _player.play_pop(true)
	if new_level != level:
		level = new_level
		await _show_banner("Level %d" % level)
	await _new_round()
	_busy = false


## Costs a life. `segment` is the wrong segment chosen, or null if time ran out.
func _lose_life(segment: Polygon2D) -> void:
	_busy = true
	lives -= 1
	_hud.set_lives(lives)
	$AudioStreamPlayer.play()
	if segment:
		_flash(segment, Color(0.35, 0.35, 0.35))
	_shake_board()
	await _player.play_shake()
	if lives <= 0:
		Global.finish_game(score)
		get_tree().change_scene_to_file.call_deferred("res://Game_Over.tscn")
		return
	await _player.play_pop(false)
	await _new_round()
	_busy = false


func _flash(segment: Polygon2D, to: Color) -> void:
	var tween := create_tween()
	tween.tween_property(segment, "modulate", to, 0.06)
	tween.tween_property(segment, "modulate", Color.WHITE, 0.25)


func _shake_board() -> void:
	var tween := create_tween()
	for offset in [Vector2(6, 0), Vector2(-6, 2), Vector2(4, -2), Vector2(-3, 1), Vector2.ZERO]:
		tween.tween_property(self, "position", offset, 0.035)


func _make_label(text: String, size: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	label.reset_size()
	return label


## Shows text that drifts up and fades out (for example "+10").
func _float_text(text: String, at: Vector2, colour: Color) -> void:
	var label := _make_label(text, 40, colour)
	label.global_position = at - label.size / 2.0
	var tween := create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y - 60.0, 0.6) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(label, "modulate:a", 0.0, 0.6).set_delay(0.2)
	tween.chain().tween_callback(label.queue_free)


## Pops a big message over the board for a moment (for example "Level 2").
func _show_banner(text: String) -> void:
	var label := _make_label(text, 64, Color(1, 0.8, 0.01))
	label.pivot_offset = label.size / 2.0
	label.global_position = _centre - label.size / 2.0
	label.scale = Vector2(0.3, 0.3)
	var tween := create_tween()
	tween.tween_property(label, "scale", Vector2.ONE, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.6)
	tween.tween_property(label, "modulate:a", 0.0, 0.25)
	await tween.finished
	label.queue_free()
