extends Control

const COUNT_UP_TIME := 0.8

@onready var _score: Label = $VBoxContainer/Card/Rows/Score
@onready var _best: Label = $VBoxContainer/Card/Rows/Best
@onready var _new_best: Control = $VBoxContainer/Card/Rows/NewBest
@onready var _entry = $VBoxContainer/Entry
@onready var _board_card: Control = $VBoxContainer/BoardCard
@onready var _scoreboard = $VBoxContainer/BoardCard/Rows/Scoreboard
@onready var _buttons: Control = $VBoxContainer/Buttons


func _ready() -> void:
	$VBoxContainer/BoardCard/Rows/Title.text = "HIGH SCORES - " + Global.difficulty.to_upper()
	_best.text = "Best: " + str(maxi(Global.high_score, Global.score))
	_best.visible = not Global.new_high_score
	# Count the score up from zero, then celebrate a new best.
	var tween := create_tween()
	tween.tween_method(_show_score, 0, Global.score, COUNT_UP_TIME) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	await tween.finished
	if Global.new_high_score:
		_new_best.visible = true
		await get_tree().process_frame
		_new_best.pivot_offset = _new_best.size / 2.0
		_new_best.scale = Vector2(0.3, 0.3)
		var pop := create_tween()
		pop.tween_property(_new_best, "scale", Vector2.ONE, 0.3) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if Global.last_rank >= 0:
		# Made the scoreboard: ask for initials before anything else.
		_buttons.visible = false
		_entry.visible = true
		var initials: String = await _entry.entered
		Global.add_entry(initials)
		_entry.visible = false
		_buttons.visible = true
		_show_board(Global.last_rank)
	else:
		_show_board(-1)


func _show_board(highlight: int) -> void:
	_scoreboard.show_board(Global.difficulty, highlight)
	_board_card.visible = true


func _show_score(value: int) -> void:
	_score.text = str(value)


func _on_button_pressed() -> void:
	Global.score = 0
	get_tree().change_scene_to_file("res://Game.tscn")


func _on_menu_button_pressed() -> void:
	Global.score = 0
	get_tree().change_scene_to_file("res://start_screen.tscn")
