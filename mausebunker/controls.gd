# controls.gd — every way to move, in one place.
#
# The player only asks three things, and doesn't care where the answer comes from:
#   move_vector()   -1..1 each way: x = right, y = back
#   take_look()     how much to turn since the last frame (radians)
#   take_jump()     was jump pressed?
#
# Sources:
#   Keyboard     W A S D move (Z Q S D on AZERTY), Space jump, Shift sprint, Ctrl sneak
#                (mouse look is in player.gd; keys can be changed in keys.gd's menu)
#   Controller   left stick move (click it to sprint), right stick look, A / Cross jump, B / Circle sneak
#   Touch        left thumb walks (joystick), right thumb looks, JUMP bottom-right;
#                each thumb keeps its job until lifted, so both can move at once
#
# Keyboard and controller go through Godot's input actions (set up in _ready),
# so adding another button later is one line.
extends Control

const STICK_RADIUS := 70.0     # pixels the thumb can move from the joystick centre
const STICK_MARGIN := 120.0    # joystick rest position, from the bottom-left corner
const JUMP_RADIUS := 50.0
const TOUCH_SENS := 0.006      # radians per pixel dragged
const PAD_LOOK_SPEED := 3.0    # radians per second with the right stick fully over
const MAX_STEP := 80.0         # pixels: a bigger look step in one event is a mix-up, skip it

var _look := Vector2.ZERO      # turning collected since the player last asked
var _jump := false
var _stick := Vector2.ZERO     # touch joystick, -1..1
var _stick_finger := -1        # which finger is on the joystick (-1 = none)
var _look_finger := -1
var _stick_centre := Vector2.ZERO
var _look_last := Vector2.ZERO # where the look finger was last seen
var _hint := true              # show "move / look" labels until the first touch


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE    # let touches through to _input below
	visible = DisplayServer.is_touchscreen_available()
	get_viewport().size_changed.connect(queue_redraw)   # phone turned: redraw in the new spot
	_bind("move_left",    [_key(KEY_A), _axis(JOY_AXIS_LEFT_X, -1)])
	_bind("move_right",   [_key(KEY_D), _axis(JOY_AXIS_LEFT_X, 1)])
	_bind("move_forward", [_key(KEY_W), _axis(JOY_AXIS_LEFT_Y, -1)])
	_bind("move_back",    [_key(KEY_S), _axis(JOY_AXIS_LEFT_Y, 1)])
	_bind("look_left",    [_axis(JOY_AXIS_RIGHT_X, -1)])
	_bind("look_right",   [_axis(JOY_AXIS_RIGHT_X, 1)])
	_bind("look_up",      [_axis(JOY_AXIS_RIGHT_Y, -1)])
	_bind("look_down",    [_axis(JOY_AXIS_RIGHT_Y, 1)])
	_bind("jump",         [_key(KEY_SPACE), _button(JOY_BUTTON_A)])
	_bind("sprint",       [_key(KEY_SHIFT), _button(JOY_BUTTON_LEFT_STICK)])
	_bind("sneak",        [_key(KEY_CTRL), _button(JOY_BUTTON_B)])


# --- what the player asks -------------------------------------------------------

func move_vector() -> Vector2:
	var keys_and_pad := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	return (keys_and_pad + _stick).limit_length(1.0)


func take_look(delta: float) -> Vector2:
	var pad := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	var l := _look + pad * PAD_LOOK_SPEED * delta
	_look = Vector2.ZERO
	return l


func take_jump() -> bool:
	var j := _jump or Input.is_action_just_pressed("jump")
	_jump = false
	return j


# --- touch ------------------------------------------------------------------------

# Positions come from the visible screen, so they follow the phone turning
# between portrait and landscape.
func _screen() -> Vector2:
	return get_viewport_rect().size


func _stick_rest() -> Vector2:
	return Vector2(STICK_MARGIN, _screen().y - STICK_MARGIN)


func _jump_button() -> Vector2:
	return _screen() - Vector2(STICK_MARGIN, STICK_MARGIN)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		visible = true          # some browsers don't say there's a touch screen until it's touched
		_hint = false
		var left_half: bool = event.position.x < _screen().x / 2
		if event.pressed:
			# Each thumb owns one half of the screen: left walks, right looks.
			# A finger keeps its job until lifted, so walking can't turn the view.
			if event.position.distance_to(_jump_button()) < JUMP_RADIUS * 1.3:
				_jump = true
			elif left_half and _stick_finger == -1:
				# Joystick: centre it where the thumb lands, so it can't be missed.
				_stick_finger = event.index
				_stick_centre = event.position
			elif not left_half and _look_finger == -1:
				_look_finger = event.index
				_look_last = event.position
		else:   # finger lifted
			if event.index == _stick_finger:
				_stick_finger = -1
				_stick = Vector2.ZERO
			elif event.index == _look_finger:
				_look_finger = -1
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == _stick_finger:
			_stick = (event.position - _stick_centre).limit_length(STICK_RADIUS) / STICK_RADIUS
			queue_redraw()
		elif event.index == _look_finger:
			# Measure from this finger's own last spot, not event.relative: with two
			# thumbs down, browsers can mix the fingers up, which made the view jump.
			var step: Vector2 = event.position - _look_last
			_look_last = event.position
			if step.length() < MAX_STEP:   # a real thumb can't leap this far in one event
				_look += step * TOUCH_SENS


func _draw() -> void:
	var faint := Color(1, 1, 1, 0.3)
	var font := get_theme_default_font()
	# Joystick: always drawn, at rest bottom-left or under the thumb.
	var centre := _stick_centre if _stick_finger != -1 else _stick_rest()
	draw_circle(centre, STICK_RADIUS, Color(0, 0, 0, 0.2))
	draw_arc(centre, STICK_RADIUS, 0, TAU, 48, faint, 3)
	draw_circle(centre + _stick * STICK_RADIUS, 28, Color(1, 1, 1, 0.5))
	# Jump button.
	draw_circle(_jump_button(), JUMP_RADIUS, faint)
	draw_string(font, _jump_button() + Vector2(-26, 7), "JUMP", HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
	if _hint:
		draw_string(font, _stick_rest() + Vector2(-60, -STICK_RADIUS - 16), "thumb here to walk",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
		# Centre the look hint in the right half, but never past the screen edge.
		var text := "drag here to look"
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		var x: float = min(_screen().x * 0.75 - w / 2, _screen().x - w - 12)
		draw_string(font, Vector2(x, _screen().y * 0.4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)


# --- input action helpers -----------------------------------------------------------

func _bind(action: String, events: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)   # 0.2 = dead zone, so a resting stick doesn't drift
	for e in events:
		InputMap.action_add_event(action, e)


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code      # by position, so it's the same keys on AZERTY/QWERTZ layouts
	return e


func _axis(axis: JoyAxis, direction: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = direction
	return e


func _button(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e
