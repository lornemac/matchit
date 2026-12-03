extends Node2D

## A ring around the centre circle that empties as the timer runs down,
## shifting from green to red as time gets short.

const RADIUS := 92.0
const WIDTH := 10.0
const TRACK_COLOUR := Color(0.85, 0.85, 0.85, 1)
const FULL_COLOUR := Color(0.1, 0.8, 0.45, 1)
const MID_COLOUR := Color(1.0, 0.7, 0.1, 1)
const LOW_COLOUR := Color(0.9, 0.15, 0.15, 1)

## How much of the time is left, from 1 (full) to 0 (out of time).
var fraction := 1.0:
	set(value):
		fraction = clampf(value, 0.0, 1.0)
		queue_redraw()


func _draw() -> void:
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 64, TRACK_COLOUR, WIDTH, true)
	if fraction <= 0.0:
		return
	var colour := LOW_COLOUR.lerp(MID_COLOUR, fraction * 2.0) if fraction < 0.5 \
		else MID_COLOUR.lerp(FULL_COLOUR, (fraction - 0.5) * 2.0)
	var start := -PI / 2.0
	draw_arc(Vector2.ZERO, RADIUS, start, start + TAU * fraction, 64, colour, WIDTH, true)
