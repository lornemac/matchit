extends Control


func _ready() -> void:
	$VBoxContainer/Score.text = "Score: " + str(Global.score)
	if Global.new_high_score:
		$VBoxContainer/Best.text = "New best!"
		var tween := create_tween().set_loops()
		tween.tween_property($VBoxContainer/Best, "modulate:a", 0.4, 0.5)
		tween.tween_property($VBoxContainer/Best, "modulate:a", 1.0, 0.5)
	else:
		$VBoxContainer/Best.text = "Best: " + str(Global.high_score)


func _on_button_pressed() -> void:
	Global.score = 0
	get_tree().change_scene_to_file("res://Game.tscn")
