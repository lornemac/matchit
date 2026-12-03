extends Control

## A small animated picture of the gameboard for the menus: four coloured
## segments around a circle that bobs towards one of them.

const COLOURS := [
	Color(0.8, 0, 0), Color(0, 0.7, 0.3), Color(1, 0.8, 0.01), Color(0.16, 0.38, 1),
]
const RADIUS := 80.0
const GAP := 0.08

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var centre := size / 2.0
	# Four wedges, rotating slowly.
	var spin := _time * 0.25
	for i in 4:
		var a0 := spin + i * TAU / 4.0 + GAP
		var a1 := spin + (i + 1) * TAU / 4.0 - GAP
		var points := PackedVector2Array([centre + Vector2.from_angle(a0) * 34.0])
		for step in 13:
			var a := lerpf(a0, a1, step / 12.0)
			points.append(centre + Vector2.from_angle(a) * RADIUS)
		points.append(centre + Vector2.from_angle(a1) * 34.0)
		draw_colored_polygon(points, COLOURS[i])
	# The circle nudges towards the matching (yellow) wedge and back.
	var target_angle := spin + 2.5 * TAU / 4.0
	var nudge := Vector2.from_angle(target_angle) * (sin(_time * 3.0) * 0.5 + 0.5) * 14.0
	draw_circle(centre + nudge, 30.0, Color.WHITE)
	draw_circle(centre + nudge, 24.0, COLOURS[2])
