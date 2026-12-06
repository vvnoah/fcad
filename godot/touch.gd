# touch.gd — on-screen controls for phones and tablets.
#
#   Left half:  put a thumb down anywhere; that spot becomes the joystick centre.
#   Right half: drag to look around.
#   JUMP:       the round button bottom-right.
#
# Each finger has its own number (event.index), so two thumbs work at once.
# The player reads `move`, and calls take_look() / take_jump() each frame.
extends Control

const STICK_RADIUS := 70.0   # pixels the thumb can move from the centre

var move := Vector2.ZERO      # -1..1 each way, read by player.gd
var _look := Vector2.ZERO     # pixels dragged since the player last asked
var _jump := false
var _stick_finger := -1       # which finger is on the joystick (-1 = none)
var _look_finger := -1
var _stick_centre := Vector2.ZERO
var _stick_thumb := Vector2.ZERO


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)   # cover the whole screen
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _jump_button() -> Vector2:
	return size - Vector2(90, 90)   # centre of the JUMP button


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.distance_to(_jump_button()) < 55:
				_jump = true
			elif event.position.x < size.x / 2 and _stick_finger == -1:
				_stick_finger = event.index
				_stick_centre = event.position
				_stick_thumb = event.position
			elif _look_finger == -1:
				_look_finger = event.index
		else:   # finger lifted
			if event.index == _stick_finger:
				_stick_finger = -1
				move = Vector2.ZERO
			elif event.index == _look_finger:
				_look_finger = -1
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == _stick_finger:
			var offset: Vector2 = (event.position - _stick_centre).limit_length(STICK_RADIUS)
			_stick_thumb = _stick_centre + offset
			move = offset / STICK_RADIUS
			queue_redraw()
		elif event.index == _look_finger:
			_look += event.relative


func take_look() -> Vector2:
	var l := _look
	_look = Vector2.ZERO
	return l


func take_jump() -> bool:
	var j := _jump
	_jump = false
	return j


func _draw() -> void:
	var faint := Color(1, 1, 1, 0.25)
	draw_circle(_jump_button(), 50, faint)
	draw_string(get_theme_default_font(), _jump_button() + Vector2(-24, 7), "JUMP",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.8))
	if _stick_finger != -1:
		draw_arc(_stick_centre, STICK_RADIUS, 0, TAU, 48, faint, 3)
		draw_circle(_stick_thumb, 28, Color(1, 1, 1, 0.4))
