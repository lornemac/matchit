extends VBoxContainer

## An arcade-style top scores table for one difficulty. Call show_board().

const RANK_NAMES := ["1ST", "2ND", "3RD", "4TH", "5TH", "6TH", "7TH", "8TH", "9TH", "10TH"]
## Each row gets its own colour, like an old arcade cabinet.
const ROW_COLOURS := [
	Color(1, 0.85, 0.1), Color(1, 0.55, 0.15), Color(1, 0.3, 0.4), Color(0.95, 0.35, 0.9),
	Color(0.6, 0.45, 1), Color(0.3, 0.7, 1), Color(0.2, 0.9, 0.8), Color(0.4, 1, 0.4),
]
const FONT_SIZE := 20

var _blink: Tween


## Fills the table. `highlight` is the row to flash (the player's new entry), or -1.
func show_board(which: String, highlight: int = -1) -> void:
	if _blink:
		_blink.kill()
	for child in get_children():
		child.queue_free()
	add_theme_constant_override("separation", 2)
	var board: Array = Global.scoreboard(which)
	var header := _row("RANK", "NAME", "SCORE", Color(1, 1, 1, 0.55), 15)
	add_child(header)
	for i in Global.SCOREBOARD_SIZE:
		var colour: Color = ROW_COLOURS[i % ROW_COLOURS.size()]
		var row: HBoxContainer
		if i < board.size():
			row = _row(RANK_NAMES[i], str(board[i]["initials"]), str(board[i]["score"]), colour)
		else:
			row = _row(RANK_NAMES[i], "---", "0", Color(colour, 0.3))
		add_child(row)
		if i == highlight:
			_blink = create_tween().set_loops()
			_blink.tween_property(row, "modulate:a", 0.2, 0.25)
			_blink.tween_property(row, "modulate:a", 1.0, 0.25)


func _row(rank: String, initials: String, value: String, colour: Color,
		size: int = FONT_SIZE) -> HBoxContainer:
	var row := HBoxContainer.new()
	for part in [[rank, 70.0, HORIZONTAL_ALIGNMENT_LEFT], [initials, 90.0, HORIZONTAL_ALIGNMENT_CENTER],
			[value, 0.0, HORIZONTAL_ALIGNMENT_RIGHT]]:
		var label := Label.new()
		label.text = part[0]
		label.custom_minimum_size.x = part[1]
		label.horizontal_alignment = part[2]
		label.add_theme_font_size_override("font_size", size)
		label.add_theme_color_override("font_color", colour)
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
		label.add_theme_constant_override("outline_size", 4)
		if part[1] == 0.0:
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
	return row
