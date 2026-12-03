extends Node2D

var score = 0
var lives = 3
var areaColour =[]
var areaCol =[]
var countdown = 3
var timer = 4
var level = 1


func _ready():
	areaCol = get_parent().mainColourRGBs.duplicate(true)
	areaColour = get_parent().mainColourNames.duplicate(true)
	setAreaColour()

func setAreaColour():
	var Areas = get_tree().get_nodes_in_group("areas")
	for area in Areas:
		if not areaCol.empty():
				randomize()
				var chooseCol = randi() % areaColour.size()
				area.color = areaCol[chooseCol]
				area.get_child(0).text = areaColour[chooseCol]
				areaColour.remove(chooseCol)
				areaCol.remove(chooseCol)
	
	

func _on_RightArea_body_entered(body):
	if $RightArea / RightAreaPoly.color == $Player.playerColourRGB:
		$Player.successfulMatch()
		countdown = timer
	else:
		loseLife()

func _on_TopArea_body_entered(body):
	if $TopArea / TopAreaPoly.color == $Player.playerColourRGB:
		$Player.successfulMatch()
		countdown = timer
	else:
		loseLife()
	
func _on_BottomArea_body_entered(body):
	if $BottomArea / BottomAreaPoly.color == $Player.playerColourRGB:
		$Player.successfulMatch()
		countdown = timer
	else:
		loseLife()
	
func _on_LeftArea_body_entered(body):
	if $LeftArea / LeftAreaPoly.color == $Player.playerColourRGB:
		$Player.successfulMatch()
		countdown = timer
	else:
		loseLife()

func setScore():
	score += 5
	$Control / VBoxContainer / scoreline / score.text = String(score)

func loseLife():
	lives -= 1
	if lives == 0:
		get_tree().change_scene("res://Game_Over.tscn")
	else:
		$Control / VBoxContainer / livesline / lives.text = String(lives)
		$AudioStreamPlayer.play()
		$Player / AnimationPlayer.play("success")
		$Player / KinematicBody2D.position = Vector2(0, 0)

var wait_time = 0
signal timeout
	
func _process(delta):
	countdown -= delta
	$Control / VBoxContainer / livesline / timer.text = String(int(countdown))
	if countdown == 4.0 or countdown == 3.0 or countdown == 2.0 or countdown == 1.0:
		$tick.play()
	if countdown < wait_time:
		countdown = timer
		emit_signal("timeout")

func _on_Gameboard_timeout():
	loseLife()
	
func difficulty():
	level = score / 100 + 1
	print("level :", level)
	if level == 1:
		areaCol.clear()
		areaColour.clear()
		areaCol = get_parent().mainColourRGBs.duplicate(true)
		areaColour = get_parent().mainColourNames.duplicate(true)
	if level == 2:
		areaCol.clear()
		areaColour.clear()
		areaCol = get_parent().level2ColourRGBs.duplicate(true)
		areaColour = get_parent().level2ColourNames.duplicate(true)
	elif level == 3:
		areaCol.clear()
		areaColour.clear()
		areaCol = get_parent().level3ColourRGBs.duplicate(true)
		areaColour = get_parent().level3ColourNames.duplicate(true)
	elif level == 4:
		areaCol.clear()
		areaColour.clear()
		areaCol = get_parent().level4ColourRGBs.duplicate(true)
		areaColour = get_parent().level4ColourNames.duplicate(true)
	elif level == 5:
		areaCol.clear()
		areaColour.clear()
		areaCol = get_parent().level4ColourRGBs.duplicate(true)
		areaColour = get_parent().level4ColourNames.duplicate(true)

