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
## White gap between neighbouring segments (the grey divider line sits in it).
const SEGMENT_GAP := 12.0
const DIVIDER_WIDTH := 10.0
## Space kept between the board and the score card.
const BOARD_BOTTOM_MARGIN := 8.0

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
## The centre of the board, in board coordinates. Set by _fit_to_screen().
var _centre := Vector2(200, 275)
## Half the board's width and height, used to tell which segment a point is in.
var _half_board := Vector2(200, 275)
@onready var _segments: Array[Polygon2D] = [
	$RightArea/RightAreaPoly,
	$TopArea/TopAreaPoly,
	$BottomArea/BottomAreaPoly,
	$LeftArea/LeftAreaPoly,
]


func _ready() -> void:
	_fit_to_screen()
	get_viewport().size_changed.connect(_fit_to_screen)
	_player.dropped.connect(_on_player_dropped)
	_player.drag_moved.connect(_on_player_drag_moved)
	_hud.set_score(score)
	_hud.set_lives(lives)
	_hud.set_level(level)
	_new_round()


func _process(delta: float) -> void:
	if _busy:
		return
	countdown -= delta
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
	_ring.fraction = 1.0
	# The segments change colour one after another, as in the 2023 version.
	for i in _segments.size():
		var pick: int = order[i]
		_segments[i].color = colours[pick]
		_segments[i].get_node("Label").text = names[pick]
		await get_tree().create_timer(SEGMENT_REVEAL_DELAY).timeout


## Returns the parts of the screen hidden by a notch, camera hole, gesture bar
## or rounded corners, in game coordinates: x = top, y = bottom.
func _screen_insets() -> Vector2:
	if not OS.has_feature("mobile"):
		return Vector2.ZERO
	var game_size := get_viewport_rect().size
	var window := Rect2(Vector2(DisplayServer.window_get_position()), Vector2(DisplayServer.window_get_size()))
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if window.size.y <= 0.0 or safe.size.y <= 0.0:
		return Vector2.ZERO
	# With the "expand" stretch aspect the game is scaled evenly to fill the window.
	var ratio := window.size.y / game_size.y
	var top := (safe.position.y - window.position.y) / ratio
	var bottom := (window.end.y - safe.end.y) / ratio
	return Vector2(maxf(top, 0.0), maxf(bottom, 0.0))


## Lays the board out to fill whatever screen it's on: the score card along the
## bottom, and the four segments filling the rest, meeting at the centre circle.
func _fit_to_screen() -> void:
	var screen := get_viewport_rect().size
	var insets := _screen_insets()
	_hud.fit(screen, insets.y)
	var board := Rect2(0.0, insets.x, screen.x, _hud.card_top() - BOARD_BOTTOM_MARGIN - insets.x)
	_centre = board.get_center()
	_half_board = board.size / 2.0

	# Each segment is the triangle between one edge of the board and its centre,
	# shrunk a little so white gaps separate it from its neighbours.
	var tl := board.position
	var tr := Vector2(board.end.x, board.position.y)
	var bl := Vector2(board.position.x, board.end.y)
	var br := board.end
	# The outer corners are pushed further out along the diagonals before
	# shrinking, so the segments still reach the screen edges; then they're
	# clipped back to the board.
	var push := func(corner: Vector2) -> Vector2:
		return corner + (corner - _centre).normalized() * SEGMENT_GAP * 3.0
	var outer := PackedVector2Array([tl, tr, br, bl])
	var edges := [
		[push.call(tr), push.call(br)],  # Right
		[push.call(tl), push.call(tr)],  # Top
		[push.call(br), push.call(bl)],  # Bottom
		[push.call(bl), push.call(tl)],  # Left
	]
	for i in _segments.size():
		var triangle := PackedVector2Array([edges[i][0], edges[i][1], _centre])
		var shrunk: Array = Geometry2D.offset_polygon(triangle, -SEGMENT_GAP / 2.0)
		var clipped: Array = Geometry2D.intersect_polygons(shrunk[0], outer) if shrunk else []
		var segment := _segments[i]
		segment.position = Vector2.ZERO
		segment.get_parent().position = Vector2.ZERO
		segment.polygon = clipped[0] if clipped else triangle

	# Grey divider lines along the two diagonals.
	for line: Line2D in [$Line2D, $Line2D2]:
		line.position = Vector2.ZERO
		line.width = DIVIDER_WIDTH
	$Line2D.points = PackedVector2Array([tl, br])
	$Line2D2.points = PackedVector2Array([tr, bl])

	# The white discs, the countdown ring and the circle all sit at the centre.
	$Sprite2.position = _centre
	$Sprite.position = _centre
	_ring.position = _centre
	_player.set_home(_centre)


## Which segment a point is over: whichever side of the board it points towards
## from the centre. Points over the white centre circle don't count.
func _segment_at(global_point: Vector2) -> Polygon2D:
	var offset := to_local(global_point) - _centre
	if offset.length() < DEAD_ZONE_RADIUS:
		return null
	# Compare against the diagonals, which run from the centre to the corners.
	if absf(offset.y) * _half_board.x > absf(offset.x) * _half_board.y:
		return _segments[1] if offset.y < 0.0 else _segments[2]
	return _segments[0] if offset.x > 0.0 else _segments[3]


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
		_hud.set_level(level)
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
	label.position = _centre - label.size / 2.0
	label.scale = Vector2(0.3, 0.3)
	var tween := create_tween()
	tween.tween_property(label, "scale", Vector2.ONE, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.6)
	tween.tween_property(label, "modulate:a", 0.0, 0.25)
	await tween.finished
	label.queue_free()
