extends Control


func _ready() -> void:
	$VBoxContainer/BestPill.visible = Global.high_score > 0
	$VBoxContainer/BestPill/Best.text = "Best: " + str(Global.high_score)
	# Let the Play button breathe gently so it invites a tap.
	var button: Button = $VBoxContainer/Button
	await get_tree().process_frame
	button.pivot_offset = button.size / 2.0
	var tween := create_tween().set_loops()
	tween.tween_property(button, "scale", Vector2(1.05, 1.05), 0.6).set_trans(Tween.TRANS_SINE)
	tween.tween_property(button, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)


func _on_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Game.tscn")
