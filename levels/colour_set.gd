@tool
class_name ColourSet
extends Resource

## One level's colours. Each set has four colours, each with a name and a
## symbol (shown in colour-blind mode), plus how the board moves on that level.
##
## To add a level: in the FileSystem dock, duplicate one of the files in
## res://levels/sets/, edit it in the Inspector, then select the Game node in
## Game.tscn and add it to Colour Sets. Levels play in the order of that list.

## A name to recognise the set by in the editor. Not shown in the game.
@export var title := ""
## The four colours, in the same order as names and symbols.
@export var colours: Array[Color] = [Color.RED, Color.GREEN, Color.YELLOW, Color.BLUE]
## What the circle says for each colour.
@export var names: Array[String] = ["red", "green", "yellow", "blue"]
## Shown on the segments and the circle in colour-blind mode. Leave empty to
## use playing card suits.
@export var symbols: Array[Texture2D] = []

@export_group("Movement")
## How fast the segments turn, in degrees per second. 0 keeps them still.
@export_range(0.0, 180.0, 1.0) var segment_spin_speed := 0.0
## Adds a bar that turns the other way and knocks the circle back to the centre.
@export var barrier := false
## How fast the barrier turns, in degrees per second.
@export_range(0.0, 360.0, 1.0) var barrier_spin_speed := 40.0

@export_group("Intro")
## A pop-up shown the first time a player reaches this set, to explain
## something new. Leave the title empty for no pop-up.
@export var intro_title := ""
@export_multiline var intro_text := ""
