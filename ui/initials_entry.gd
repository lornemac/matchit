extends VBoxContainer

## Three-letter arcade name entry. Tap the arrows (or type) to pick each letter,
## then press OK. Emits `entered` with the initials.

signal entered(initials: String)

const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
const UP := preload("res://ui/arrow_up.svg")
const DOWN := preload("res://ui/arrow_down.svg")
const FONT := preload("res://Modak-Regular.ttf")

var _letters: Array[int] = [0, 0, 0]
var _labels: Array[Label] = []
var _slot := 0


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	var prompt := Label.new()
	prompt.text = "NEW HIGH SCORE! ENTER YOUR INITIALS"
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_color_override("font_color", Color(1, 0.85, 0.1))
	prompt.add_theme_font_size_override("font_size", 15)
	add_child(prompt)
	var start: String = (Global.last_initials + "AAA").substr(0, 3)
	var columns := HBoxContainer.new()
	columns.alignment = BoxContainer.ALIGNMENT_CENTER
	columns.add_theme_constant_override("separation", 18)
	add_child(columns)
	for i in 3:
		_letters[i] = maxi(LETTERS.find(start[i]), 0)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 0)
		columns.add_child(column)
		column.add_child(_arrow(UP, i, 1))
		var label := Label.new()
		label.custom_minimum_size = Vector2(56, 0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_override("font", FONT)
		label.add_theme_font_size_override("font_size", 56)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 10)
		label.mouse_filter = Control.MOUSE_FILTER_STOP
		label.gui_input.connect(_on_letter_input.bind(i))
		column.add_child(label)
		_labels.append(label)
		column.add_child(_arrow(DOWN, i, -1))
	var ok := Button.new()
	ok.text = "OK"
	ok.custom_minimum_size = Vector2(140, 0)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(_finish)
	add_child(ok)
	_refresh()


func _arrow(icon: Texture2D, slot: int, step: int) -> Button:
	var button := Button.new()
	button.icon = icon
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.pressed.connect(_step.bind(slot, step))
	return button


func _step(slot: int, step: int) -> void:
	_slot = slot
	_letters[slot] = posmod(_letters[slot] + step, LETTERS.length())
	_refresh()


func _on_letter_input(event: InputEvent, slot: int) -> void:
	if event is InputEventMouseButton and event.pressed:
		_slot = slot
		_refresh()


## Typing on a keyboard fills the letters in order too.
func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var key := event as InputEventKey
	if key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		_finish()
	elif key.keycode == KEY_BACKSPACE:
		_slot = maxi(_slot - 1, 0)
	elif key.keycode == KEY_LEFT:
		_slot = maxi(_slot - 1, 0)
	elif key.keycode == KEY_RIGHT:
		_slot = mini(_slot + 1, 2)
	elif key.keycode == KEY_UP:
		_step(_slot, 1)
	elif key.keycode == KEY_DOWN:
		_step(_slot, -1)
	else:
		var typed := char(key.unicode).to_upper()
		var index := LETTERS.find(typed) if typed != "" else -1
		if index < 0:
			return
		_letters[_slot] = index
		_slot = mini(_slot + 1, 2)
	_refresh()
	get_viewport().set_input_as_handled()


func _refresh() -> void:
	for i in 3:
		_labels[i].text = LETTERS[_letters[i]]
		_labels[i].add_theme_color_override(
			"font_color", Color(1, 0.85, 0.1) if i == _slot else Color.WHITE)


func _finish() -> void:
	var initials := ""
	for i in 3:
		initials += LETTERS[_letters[i]]
	entered.emit(initials)
