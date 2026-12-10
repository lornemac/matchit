extends Control

## The top scores for each difficulty, with a tab per difficulty.

const LABELS := {"easy": "Easy", "normal": "Normal", "hard": "Hard"}

@onready var _scoreboard = $VBoxContainer/BoardCard/Scoreboard


func _ready() -> void:
	var group := ButtonGroup.new()
	for key: String in Global.DIFFICULTIES:
		var tab := Button.new()
		tab.text = LABELS[key]
		tab.toggle_mode = true
		tab.button_group = group
		tab.theme_type_variation = &"SecondaryButton"
		tab.add_theme_font_size_override("font_size", 20)
		tab.custom_minimum_size = Vector2(100, 0)
		tab.set_pressed_no_signal(key == Global.difficulty)
		tab.pressed.connect(_scoreboard.show_board.bind(key, -1))
		$VBoxContainer/Tabs.add_child(tab)
	_scoreboard.show_board(Global.difficulty)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://start_screen.tscn")
