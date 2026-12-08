extends Node2D

## The barrier on later levels: a little caterpillar that sweeps round the
## board the opposite way to the segments. Touching it knocks the circle back.

## How fat each body ball is. Also used for collisions.
const RADIUS := 17.0
const BODY_COLOURS := [Color(0.55, 0.3, 0.95), Color(0.95, 0.35, 0.65)]
const OUTLINE := Color(0.13, 0.11, 0.22)
const BALLS := 6

var from := Vector2.ZERO
var to := Vector2.RIGHT * 100.0
var _time := 0.0
var _blink := 0.0


func set_ends(new_from: Vector2, new_to: Vector2) -> void:
	from = new_from
	to = new_to
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_blink -= delta
	if _blink < -0.12:
		_blink = randf_range(1.5, 4.0)
	queue_redraw()


func _draw() -> void:
	var along := to - from
	var side := along.orthogonal().normalized()
	var centres: Array[Vector2] = []
	for k in BALLS:
		var t := float(k) / (BALLS - 1)
		var wiggle := sin(_time * 7.0 + k * 0.9) * 3.0
		centres.append(from + along * t + side * wiggle)
	# Outline first, then the coloured balls, tail to head.
	for c in centres:
		draw_circle(c, RADIUS + 3.0, OUTLINE)
	for k in BALLS:
		var r := RADIUS * (1.15 if k == BALLS - 1 else 1.0)
		draw_circle(centres[k], r, BODY_COLOURS[k % BODY_COLOURS.size()])
	# A face on the head, looking the way it's travelling.
	var head: Vector2 = centres[BALLS - 1]
	var forward := along.normalized()
	var look := -side * 2.5
	for s: float in [-1.0, 1.0]:
		var eye: Vector2 = head + forward * 2.0 + side * s * 7.0
		if _blink < 0.0:
			draw_line(eye - side * 4.0, eye + side * 4.0, OUTLINE, 2.0)
		else:
			draw_circle(eye, 5.5, Color.WHITE)
			draw_circle(eye + look, 2.6, OUTLINE)
	# Two little antennae.
	for s: float in [-1.0, 1.0]:
		var base: Vector2 = head + forward * RADIUS * 0.8 + side * s * 6.0
		var tip: Vector2 = base + forward * 9.0 + side * s * 6.0
		draw_line(base, tip, OUTLINE, 2.5)
		draw_circle(tip, 3.5, BODY_COLOURS[1])
