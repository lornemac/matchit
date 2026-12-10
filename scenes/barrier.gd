extends Node2D

## The barrier on later levels: a little caterpillar that crawls round the
## outside of the timer ring, the opposite way to the segments. The circle has
## to leave the middle past it, and touching it knocks the circle back.

## How fat each body ball is. Also used for collisions.
const RADIUS := 15.0
const BODY_COLOURS := [Color(0.2, 0.75, 0.45), Color(0.45, 0.88, 0.35)]
const OUTLINE := Color(0.13, 0.11, 0.22)
const BALLS := 9
## How far round the ring the caterpillar stretches, in radians (about 80°).
const SPAN := 1.4

## Where the ring's centre is, how far out the caterpillar crawls, and the
## angle of its head. It crawls towards smaller angles (anticlockwise).
var centre := Vector2.ZERO
var orbit := 122.0
var head_angle := 0.0
var _time := 0.0
var _blink := 0.0
var _balls: Array[Vector2] = []


func set_orbit(new_centre: Vector2, new_orbit: float, new_head_angle: float) -> void:
	centre = new_centre
	orbit = new_orbit
	head_angle = new_head_angle
	_place_balls()
	queue_redraw()


## True when a circle of `radius` at `point` touches the caterpillar.
func touches(point: Vector2, radius: float) -> bool:
	for ball in _balls:
		if point.distance_to(ball) < RADIUS + radius:
			return true
	return false


func _process(delta: float) -> void:
	_time += delta
	_blink -= delta
	if _blink < -0.12:
		_blink = randf_range(1.5, 4.0)
	_place_balls()
	queue_redraw()


## Lays the body balls along the ring, tail first, head last. A wave runs
## along the body so it looks like it's crawling.
func _place_balls() -> void:
	_balls.clear()
	for k in BALLS:
		var t := float(k) / (BALLS - 1)
		var angle := head_angle + SPAN * (1.0 - t)
		var hump := maxf(sin(_time * 9.0 - k * 0.9), 0.0) * 5.0
		_balls.append(centre + Vector2.from_angle(angle) * (orbit + hump))


func _draw() -> void:
	if _balls.is_empty():
		return
	# Outline first, then the coloured balls, tail to head.
	for c in _balls:
		draw_circle(c, RADIUS + 3.0, OUTLINE)
	for k in BALLS:
		var r := RADIUS * (1.2 if k == BALLS - 1 else 1.0)
		draw_circle(_balls[k], r, BODY_COLOURS[k % BODY_COLOURS.size()])
	# A face on the head, looking the way it's crawling.
	var head: Vector2 = _balls[BALLS - 1]
	var outward := Vector2.from_angle(head_angle)
	var forward := Vector2(outward.y, -outward.x)
	for s: float in [-1.0, 1.0]:
		var eye: Vector2 = head + forward * 4.0 + outward * s * 6.5
		if _blink < 0.0:
			draw_line(eye - outward * 4.0, eye + outward * 4.0, OUTLINE, 2.0)
		else:
			draw_circle(eye, 5.0, Color.WHITE)
			draw_circle(eye + forward * 2.0, 2.4, OUTLINE)
	# Two little antennae.
	for s: float in [-1.0, 1.0]:
		var base: Vector2 = head + forward * RADIUS * 0.8 + outward * s * 6.0
		var tip: Vector2 = base + forward * 9.0 + outward * s * 6.0
		draw_line(base, tip, OUTLINE, 2.5)
		draw_circle(tip, 3.5, BODY_COLOURS[1])
