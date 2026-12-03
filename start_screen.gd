extends Control


func _ready() -> void:
	var best: Label = $VBoxContainer/Best
	best.visible = Global.high_score > 0
	best.text = "Best: " + str(Global.high_score)


func _on_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Game.tscn")
