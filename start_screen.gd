extends Control

const DIFFICULTY_LABELS := {"easy": "Easy", "normal": "Normal", "hard": "Hard"}

var _difficulty_buttons := {}


func _ready() -> void:
	var colour_blind: Button = $VBoxContainer/Options/ColourBlindButton
	colour_blind.set_pressed_no_signal(Global.colour_blind)
	_update_colour_blind_text()
	_build_difficulty_buttons()
	# Let the Play button breathe gently so it invites a tap.
	var button: Button = $VBoxContainer/Button
	await get_tree().process_frame
	button.pivot_offset = button.size / 2.0
	var tween := create_tween().set_loops()
	tween.tween_property(button, "scale", Vector2(1.05, 1.05), 0.6).set_trans(Tween.TRANS_SINE)
	tween.tween_property(button, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)


## Three toggle buttons, only one of which can be on.
func _build_difficulty_buttons() -> void:
	var group := ButtonGroup.new()
	for key: String in Global.DIFFICULTIES:
		var choice := Button.new()
		choice.text = DIFFICULTY_LABELS[key]
		choice.toggle_mode = true
		choice.button_group = group
		choice.theme_type_variation = &"SecondaryButton"
		choice.add_theme_font_size_override("font_size", 20)
		choice.custom_minimum_size = Vector2(100, 0)
		choice.set_pressed_no_signal(key == Global.difficulty)
		choice.pressed.connect(_on_difficulty_pressed.bind(key))
		$VBoxContainer/Difficulty.add_child(choice)
		_difficulty_buttons[key] = choice


func _on_difficulty_pressed(key: String) -> void:
	Global.difficulty = key


func _on_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Game.tscn")


func _on_scores_pressed() -> void:
	get_tree().change_scene_to_file("res://high_scores.tscn")


func _on_colour_blind_toggled(on: bool) -> void:
	Global.colour_blind = on
	_update_colour_blind_text()


func _update_colour_blind_text() -> void:
	$VBoxContainer/Options/ColourBlindButton.text = \
		"Colour-blind: " + ("on" if Global.colour_blind else "off")
