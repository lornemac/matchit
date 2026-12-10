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

## Levels and colour sets

Each level is a colour set file in `levels/sets/`. A set holds four colours,
the name the circle shows for each, a symbol for each (used in colour-blind
mode), and how the board moves on that level.

- **Edit a level:** double-click its file in the FileSystem dock and change it
  in the Inspector.
- **Add a level:** right-click a set file, choose **Duplicate**, edit the copy,
  then open `Game.tscn`, select the **Game** node and add the new file to
  **Colour Sets** in the Inspector. Levels play in that list's order, one per
  100 points, and random sets repeat after the last one.
- **Add a symbol:** drop a square white SVG or PNG into `levels/symbols/` and
  pick it in a set's **Symbols** list.

As shipped: levels 1 to 4 are still (card suit symbols), 5 to 8 turn and speed
up (shapes), and 9 to 12 add a barrier turning the other way (weather symbols).

## Difficulty and scores

The start screen has Easy, Normal and Hard. What each one changes is in
`DIFFICULTY_SETTINGS` at the top of `global.gd`: how quickly the timer
shrinks, a multiplier on every set's turning speeds, a minimum turning speed
(Hard turns from level 1) and the level the barrier appears from (Hard: 5).

Each difficulty keeps its own top 8 scoreboard on the device. A score that
makes the board asks for three initials, arcade style. Scores are saved in
`user://matchit.cfg`; delete that file to reset everything.

## Project layout

- `start_screen.tscn`, `Game_Over.tscn`: menus.
- `Game.tscn` / `Game.gd`: the list of levels and the gameboard.
- `levels/`: the `ColourSet` resource script, the set files and the symbols.
- `scenes/main.tscn` / `main.gd`: the gameboard, timer, lives and scoring.
- `player/Player.tscn` / `player.gd`: the draggable centre circle.
- `Control.tscn` / `gui.gd`: score, lives and countdown display.
