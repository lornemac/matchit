extends Node2D

export var PlayerColourText =[]
export var PlayerColours =[]
var myColour = ""
var playerColourRGB = ""

func _ready():
	setPlayerColour()
	
func setPlayerColour():
	if get_parent().level == 1:
		PlayerColours = get_parent().get_parent().mainColourRGBs
		PlayerColourText = get_parent().get_parent().mainColourNames
		print("level 1 colours: ", PlayerColours)
	elif get_parent().level == 2:
		PlayerColours = get_parent().get_parent().level2ColourRGBs
		PlayerColourText = get_parent().get_parent().level2ColourNames
		print("level 2 colours: ", PlayerColours)
	elif get_parent().level == 3:
		PlayerColours = get_parent().get_parent().level3ColourRGBs
		PlayerColourText = get_parent().get_parent().level3ColourNames
		print("level 3 colours: ", PlayerColours)
	elif get_parent().level == 4:
		PlayerColours = get_parent().get_parent().level4ColourRGBs
		PlayerColourText = get_parent().get_parent().level4ColourNames
		print("level 4 colours: ", PlayerColours)
	randomize()
	var chosenColour = randi() % PlayerColourText.size()
	playerColourRGB = PlayerColours[chosenColour]
	myColour = PlayerColourText[chosenColour]
	$KinematicBody2D / color.text = myColour
	$KinematicBody2D / Sprite.set_modulate(PlayerColours[chosenColour])

func successfulMatch():
	get_parent().difficulty()
	$AudioStreamPlayer.play()
	$AnimationPlayer.play("success")

func reset():
	$KinematicBody2D.position = Vector2(0, 0)
	get_parent().setScore()
	setPlayerColour()
	get_parent().setAreaColour()


