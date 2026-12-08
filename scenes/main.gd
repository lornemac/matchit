extends Node2D

## The gameboard: four coloured segments around a draggable centre circle.
## Drag the circle onto the segment whose colour matches it before time runs out.
## A wrong segment or running out of time costs a life.

const POINTS_PER_MATCH := 10
const POINTS_PER_LEVEL := 100
const START_LIVES := 5
## Time allowed per match. It starts at START_TIME and eases towards MIN_TIME:
## each match keeps the difficulty's time_decay share of the time above the
## minimum (see DIFFICULTY_SETTINGS in global.gd), so it speeds up quickly at
## first and then levels off.
const START_TIME := 4.0
const MIN_TIME := 1.5
## Drops this close to the centre (over the white circle) don't count as a choice.
const DEAD_ZONE_RADIUS := 72.0
const SEGMENT_REVEAL_DELAY := 0.1
const HOVER_BRIGHTNESS := 1.25
## White gap between neighbouring segments (the grey divider line sits in it).
const SEGMENT_GAP := 12.0
const DIVIDER_WIDTH := 10.0
## Space kept between the board and the score card.
const BOARD_BOTTOM_MARGIN := 8.0
## The barrier: a bar that turns the opposite way to the segments on some levels
## and knocks the circle back to the centre if it touches it.
const BARRIER_INNER := 90.0
## Roughly the circle's radius, for barrier collisions.
const PLAYER_RADIUS := 26.0
## Size of the colour-blind symbols on the segments.
const SYMBOL_SCALE := Vector2(0.5, 0.5)

const FONT := preload("res://Modak-Regular.ttf")
const BARRIER_SCRIPT := preload("res://scenes/barrier.gd")
const SOUND_BUMP := preload("res://sounds/bump.wav")
const SOUND_LEVEL_UP := preload("res://sounds/level_up.wav")
const SOUND_POPUP := preload("res://sounds/popup.wav")

var score := 0
var lives := START_LIVES
var level := 1
var matches := 0
var time_limit := START_TIME
var countdown := START_TIME

var _busy := false
var _last_whole_second := 0
var _hovered: Polygon2D = null
## The colour set being played, and how far the segments and barrier have turned.
var _set: ColourSet
var _spin := 0.0
var _barrier_angle := 0.0
## The caterpillar barrier (scenes/barrier.gd).
var _barrier
var _sfx: AudioStreamPlayer
var _symbols: Array[Sprite2D] = []
## The playing area, and a radius big enough to reach its corners.
var _board := Rect2(0, 0, 400, 550)
var _radius := 500.0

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
	_set = _game.colour_set(level)
	for segment in _segments:
		var symbol := Sprite2D.new()
		symbol.scale = SYMBOL_SCALE
		symbol.visible = false
		segment.add_child(symbol)
		_symbols.append(symbol)
	_barrier = BARRIER_SCRIPT.new()
	_barrier.visible = false
	_sfx = AudioStreamPlayer.new()
	add_child(_sfx)
	add_child(_barrier)
	move_child(_barrier, _player.get_index())
	_fit_to_screen()
	get_viewport().size_changed.connect(_fit_to_screen)
	_player.dropped.connect(_on_player_dropped)
	_player.drag_moved.connect(_on_player_drag_moved)
	_hud.set_score(score)
	_hud.set_lives(lives)
	_hud.set_level(level)
	_set_busy(true)
	await _new_round()
	await _show_new_intros()
	_set_busy(false)


func _process(delta: float) -> void:
	_animate_board(delta)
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
	_set = _game.colour_set(level)
	var colours: Array[Color] = _set.colours
	var names: Array[String] = _set.names
	var order := range(colours.size())
	order.shuffle()
	var target: int = randi() % colours.size()
	_player.set_colour(colours[target], names[target], _game.symbol_for(_set, target))
	_barrier.visible = _barrier_on()
	_update_board_shapes()
	countdown = time_limit
	_last_whole_second = ceili(countdown)
	_ring.fraction = 1.0
	# The segments change colour one after another, as in the 2023 version.
	for i in _segments.size():
		var pick: int = order[i]
		_segments[i].color = colours[pick]
		_segments[i].get_node("Label").text = names[pick]
		_symbols[i].texture = _game.symbol_for(_set, pick)
		_symbols[i].visible = Global.colour_blind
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
	_board = board
	_centre = board.get_center()
	_half_board = board.size / 2.0
	_radius = _half_board.length() + SEGMENT_GAP * 4.0
	_update_board_shapes()

	# The white discs, the countdown ring and the circle all sit at the centre.
	$Sprite2.position = _centre
	$Sprite.position = _centre
	_ring.position = _centre
	_player.set_home(_centre)


## Where each segment starts (as an angle from the centre, before turning) and
## how wide it is, in the order of _segments: right, top, bottom, left.
## Still boards split along the diagonals so the segments reach the corners;
## turning boards use four equal quarters.
func _segment_spans() -> Array[Vector2]:
	var half := PI / 4.0
	if _spin_speed() <= 0.0:
		half = atan2(_half_board.y, _half_board.x)
	return [
		Vector2(-half, half * 2.0),  # Right
		Vector2(PI + half, PI - half * 2.0),  # Top
		Vector2(half, PI - half * 2.0),  # Bottom
		Vector2(PI - half, half * 2.0),  # Left
	]


## How far a ray from the centre at `angle` goes before leaving the board.
func _distance_to_edge(angle: float) -> float:
	var dir := Vector2.from_angle(angle)
	var t := INF
	if dir.x > 0.001:
		t = minf(t, (_board.end.x - _centre.x) / dir.x)
	elif dir.x < -0.001:
		t = minf(t, (_board.position.x - _centre.x) / dir.x)
	if dir.y > 0.001:
		t = minf(t, (_board.end.y - _centre.y) / dir.y)
	elif dir.y < -0.001:
		t = minf(t, (_board.position.y - _centre.y) / dir.y)
	return t


## Redraws the segments, their symbols and the divider lines for the current
## screen size and turn. Each segment is a slice of a big disc around the
## centre, with white gaps between slices, cut off at the edges of the board.
func _update_board_shapes() -> void:
	var outer := PackedVector2Array([
		_board.position, Vector2(_board.end.x, _board.position.y),
		_board.end, Vector2(_board.position.x, _board.end.y),
	])
	var spans := _segment_spans()
	for i in _segments.size():
		var start := spans[i].x + _spin
		var width := spans[i].y
		var wedge := PackedVector2Array([_centre])
		for step in 25:
			wedge.append(_centre + Vector2.from_angle(start + width * step / 24.0) * _radius)
		var shrunk: Array = Geometry2D.offset_polygon(wedge, -SEGMENT_GAP / 2.0)
		var clipped: Array = Geometry2D.intersect_polygons(shrunk[0], outer) if shrunk else []
		var segment := _segments[i]
		segment.position = Vector2.ZERO
		segment.get_parent().position = Vector2.ZERO
		segment.polygon = clipped[0] if clipped else wedge
		# The symbol sits partway out along the middle of the segment.
		var middle := start + width / 2.0
		var reach := maxf(_distance_to_edge(middle) * 0.62, DEAD_ZONE_RADIUS + 40.0)
		_symbols[i].position = _centre + Vector2.from_angle(middle) * reach

	# Grey divider lines through the centre, along the segment edges.
	var dividers: Array[Line2D] = [$Line2D, $Line2D2]
	var edges := [spans[0].x + _spin, spans[2].x + _spin]
	for k in dividers.size():
		var line := dividers[k]
		line.position = Vector2.ZERO
		line.width = DIVIDER_WIDTH
		var a: float = edges[k]
		line.points = PackedVector2Array([
			_centre + Vector2.from_angle(a) * _distance_to_edge(a),
			_centre + Vector2.from_angle(a + PI) * _distance_to_edge(a + PI),
		])


## Turns the segments and the barrier, if this level has them moving.
func _animate_board(delta: float) -> void:
	if _set == null:
		return
	if _spin_speed() > 0.0:
		_spin = fposmod(_spin + deg_to_rad(_spin_speed()) * delta, TAU)
		_update_board_shapes()
		if _player.is_dragging():
			_set_hovered(_segment_at(_player.global_position))
	if _barrier_on():
		_barrier_angle = fposmod(_barrier_angle - deg_to_rad(_barrier_speed()) * delta, TAU)
		var dir := Vector2.from_angle(_barrier_angle)
		var outer := minf(_half_board.x, _half_board.y) * 0.8
		var from := _centre + dir * BARRIER_INNER
		var to := _centre + dir * outer
		_barrier.set_ends(from, to)
		if _player.is_dragging() and not _busy:
			var p: Vector2 = to_local(_player.global_position)
			var nearest := Geometry2D.get_closest_point_to_segment(p, from, to)
			if p.distance_to(nearest) < _barrier.RADIUS + PLAYER_RADIUS:
				_knock_back()


## The circle hit the barrier: it drops and slides back to the centre.
func _knock_back() -> void:
	_player.cancel_drag()
	_player.return_home()
	_set_hovered(null)
	_play(SOUND_BUMP)
	var tween := create_tween()
	tween.tween_property(_barrier, "modulate", Color(2, 2, 2), 0.05)
	tween.tween_property(_barrier, "modulate", Color.WHITE, 0.2)


## Which segment a point is over, by its angle from the centre.
## Points over the white centre circle don't count.
func _segment_at(global_point: Vector2) -> Polygon2D:
	var offset := to_local(global_point) - _centre
	if offset.length() < DEAD_ZONE_RADIUS:
		return null
	var angle := offset.angle()
	var spans := _segment_spans()
	for i in _segments.size():
		if fposmod(angle - (spans[i].x + _spin), TAU) < spans[i].y:
			return _segments[i]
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
	_set_busy(true)
	score += POINTS_PER_MATCH
	matches += 1
	time_limit = MIN_TIME + (START_TIME - MIN_TIME) * pow(Global.settings()["time_decay"], matches)
	var new_level := score / POINTS_PER_LEVEL + 1
	_hud.set_score(score)
	_flash(segment, Color(1.8, 1.8, 1.8))
	_float_text("+%d" % POINTS_PER_MATCH, at, Color(0.1, 0.86, 0.58))
	await _player.play_pop(true)
	if new_level != level:
		level = new_level
		_hud.set_level(level)
		_play(SOUND_LEVEL_UP)
		await _show_banner("Level %d" % level)
	await _new_round()
	await _show_new_intros()
	_set_busy(false)


## Costs a life. `segment` is the wrong segment chosen, or null if time ran out.
func _lose_life(segment: Polygon2D) -> void:
	_set_busy(true)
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
	_set_busy(false)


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


## While busy the timer stops and the circle can't be picked up, so nothing
## can be dragged while the board animates, changes level or shows a pop-up.
func _set_busy(on: bool) -> void:
	_busy = on
	_player.locked = on
	if on:
		_player.cancel_drag()
		_set_hovered(null)


func _play(stream: AudioStream) -> void:
	_sfx.stream = stream
	_sfx.play()


## Pops up a card explaining something new about this colour set, and waits
## for the player to tap "Got it". Shown once per player.
func _show_intro(colour_set_: ColourSet) -> void:
	_play(SOUND_POPUP)
	var screen := get_viewport_rect().size
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.45)
	overlay.position = -position
	overlay.size = screen
	overlay.modulate.a = 0.0
	add_child(overlay)

	# A CenterContainer keeps the card in the middle once its size is known.
	var centre := CenterContainer.new()
	centre.size = screen
	overlay.add_child(centre)
	var card_width := minf(screen.x - 48.0, 340.0)
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	card.custom_minimum_size = Vector2(card_width, 0)
	centre.add_child(card)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	card.add_child(rows)

	var icon := TextureRect.new()
	icon.texture = _game.symbol_for(colour_set_, 0)
	icon.custom_minimum_size = Vector2(64, 64)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rows.add_child(icon)
	var title := Label.new()
	title.theme_type_variation = &"Big"
	title.text = colour_set_.intro_title
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(title)
	var text := Label.new()
	text.text = colour_set_.intro_text
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Wrapped text needs a width, or it measures one letter per line.
	text.custom_minimum_size = Vector2(card_width - 40.0, 0)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(text)
	var button := Button.new()
	button.text = "Got it"
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rows.add_child(button)

	# Centre the card, then pop it in and wobble the icon.
	await get_tree().process_frame
	card.pivot_offset = card.size / 2.0
	card.scale = Vector2(0.3, 0.3)
	var tween := create_tween().set_parallel()
	tween.tween_property(overlay, "modulate:a", 1.0, 0.15)
	tween.tween_property(card, "scale", Vector2.ONE, 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	icon.pivot_offset = icon.custom_minimum_size / 2.0
	var wobble := create_tween().set_loops()
	wobble.tween_property(icon, "rotation", 0.25, 0.4).set_trans(Tween.TRANS_SINE)
	wobble.tween_property(icon, "rotation", -0.25, 0.4).set_trans(Tween.TRANS_SINE)

	await button.pressed
	Global.mark_intro_seen(colour_set_.intro_title)
	wobble.kill()
	var out := create_tween().set_parallel()
	out.tween_property(overlay, "modulate:a", 0.0, 0.15)
	out.tween_property(card, "scale", Vector2(0.8, 0.8), 0.15)
	await out.finished
	overlay.queue_free()


## How fast the segments turn now (degrees a second), after the difficulty.
func _spin_speed() -> float:
	if _set == null:
		return 0.0
	var tuning := Global.settings()
	return maxf(_set.segment_spin_speed * tuning["spin_scale"], tuning["min_spin"])


## Whether the barrier is out on this level.
func _barrier_on() -> bool:
	if _set == null:
		return false
	var from_level: int = Global.settings()["barrier_from_level"]
	return _set.barrier or (from_level > 0 and level >= from_level)


func _barrier_speed() -> float:
	return _set.barrier_spin_speed * Global.settings()["spin_scale"]


## Shows the intro pop-up for anything on the board the player hasn't seen
## explained yet. Intros live on colour sets: a set with a barrier explains
## the barrier, any other set with turning segments explains turning.
func _show_new_intros() -> void:
	for colour_set_: ColourSet in _game.colour_sets:
		if colour_set_.intro_title == "" or colour_set_.intro_title in Global.seen_intros:
			continue
		var showing := _barrier_on() if colour_set_.barrier \
			else (colour_set_.segment_spin_speed > 0.0 and _spin_speed() > 0.0)
		if showing:
			await _show_intro(colour_set_)
