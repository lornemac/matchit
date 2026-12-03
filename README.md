# Matchit

A quick-reflex colour matching game for phones, made with Godot.

Drag the circle in the middle onto the outer segment with the matching colour
before the timer runs out. A wrong segment, or running out of time, costs a
life. Every match makes the next timer a little shorter, and every 100 points
moves you on to a new, trickier colour set.

## Running it

1. Install [Godot 4.7](https://godotengine.org/download) (the standard build, not .NET).
2. Open Godot, choose **Import**, and pick this folder's `project.godot`.
3. Press **F5** to play. The mouse stands in for a finger.

## Project layout

- `start_screen.tscn`, `Game_Over.tscn`: menus.
- `Game.tscn` / `Game.gd`: holds the colour sets and the gameboard.
- `scenes/main.tscn` / `main.gd`: the gameboard, timer, lives and scoring.
- `player/Player.tscn` / `player.gd`: the draggable centre circle.
- `Control.tscn` / `gui.gd`: score, lives and countdown display.
