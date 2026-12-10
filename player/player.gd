extends Node2D

## The centre circle. The player drags it onto the outer segment whose colour
## matches. It reports where it was let go and the board decides what happens.

signal dropped(global_drop_position: Vector2)
signal drag_moved(global_position_now: Vector2)

const GRAB_RADIUS := 50.0
const SPRITE_SCALE := Vector2(0.5, 0.5)
## How much bigger the circle gets while it's held, so it feels picked up.
const LIFT_SCALE := 1.15

var colour := Color.WHITE
var colour_name := ""
## While locked the circle can't be picked up. The board locks it whenever it
## is busy (animations, level changes, pop-ups).
var locked := false

var _home := Vector2.ZERO
var _dragging := false
var _grab_offset := Vector2.ZERO

@onready var _sprite: Sprite2D = $Sprite
@onready var _label: Label = $color
@onready var _symbol: Sprite2D = $Sprite/Symbol
@onready var _sound: AudioStreamPlayer = $AudioStreamPlayer


func _ready() -> void:
	_home = position


func _unhandled_input(event: InputEvent) -> void:
	if locked:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var pointer := get_global_mouse_position()
		if event.pressed and global_position.distance_to(pointer) <= GRAB_RADIUS:
			_dragging = true
			_grab_offset = global_position - pointer
			_set_lifted(true)
			get_viewport().set_input_as_handled()
		elif not event.pressed and _dragging:
			_dragging = false
			_set_lifted(false)
			get_viewport().set_input_as_handled()
			dropped.emit(global_position)
	elif event is InputEventMouseMotion and _dragging:
		global_position = get_global_mouse_position() + _grab_offset
		drag_moved.emit(global_position)
		get_viewport().set_input_as_handled()


func _set_lifted(lifted: bool) -> void:
	var target := Vector2.ONE * (LIFT_SCALE if lifted else 1.0)
	create_tween().tween_property(self, "scale", target, 0.08)


## Moves the circle's resting place (when the screen size changes).
func set_home(new_home: Vector2) -> void:
	_home = new_home
	if not _dragging:
		position = _home


func set_colour(new_colour: Color, new_name: String, symbol: Texture2D = null) -> void:
	colour = new_colour
	colour_name = new_name
	_label.text = new_name
	_sprite.self_modulate = new_colour
	# In colour-blind mode the symbol replaces the name.
	var show_symbol := Global.colour_blind and symbol != null
	_symbol.texture = symbol
	_symbol.visible = show_symbol
	_label.visible = not show_symbol


func is_dragging() -> bool:
	return _dragging


## Lets go of the circle (for example when the timer runs out mid-drag).
func cancel_drag() -> void:
	if _dragging:
		_dragging = false
		_set_lifted(false)


## Slides back to the centre without any fuss (dropped on no segment).
func return_home() -> void:
	var tween := create_tween()
	tween.tween_property(self, "position", _home, 0.15) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Pops and fades the circle, then puts it back in the centre.
## Matches the 2020 "success" animation: scale 0.5 -> 1 -> 0.5, then fade out.
func play_pop(with_sound: bool) -> void:
	cancel_drag()
	if with_sound:
		_sound.play()
	var tween := create_tween()
	tween.tween_property(_sprite, "scale", SPRITE_SCALE * 2.0, 0.1)
	tween.tween_property(_sprite, "scale", SPRITE_SCALE, 0.1)
	tween.tween_interval(0.1)
	tween.tween_property(_sprite, "modulate:a", 0.0, 0.2)
	await tween.finished
	position = _home
	_sprite.modulate.a = 1.0


## Shakes the circle side to side (wrong segment or out of time).
func play_shake() -> void:
	var label_x := _label.position.x
	var tween := create_tween()
	for offset in [8.0, -8.0, 6.0, -6.0, 0.0]:
		tween.tween_property(_sprite, "position:x", offset, 0.04)
		tween.parallel().tween_property(_label, "position:x", label_x + offset, 0.04)
	await tween.finished
