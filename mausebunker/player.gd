# player.gd — walk around in first person: keys + mouse, touch, or a controller.
#
#   Laptop:      W A S D walk · mouse look · Space jump · Shift sprint · Ctrl sneak · Esc = keys menu
#                (crank.gd: C crank · F light · G flash)
#
# Sprint: faster than the monster, but loud and it costs breath (stamina: 5 s, back in 8 s).
# Sneak:  low, slow, silent, and harder to spot. Hold Ctrl (on a phone: SNEAK switches it on/off).
#   Phone:       joystick bottom-left · drag right half to look · JUMP button
#   Controller:  left stick walk · right stick look · A / Cross jump
# Keys, touch and controller all live in controls.gd; this file just asks it.
#
# Smooth camera (no jitter when circling an object):
#   Physics runs 60 times a second, the screen may draw more or less often.
#   With physics interpolation on (project.godot), Godot smooths the body between
#   physics steps. The camera is "top level": it doesn't inherit the body's movement,
#   it copies the *smoothed* body position every drawn frame and turns straight away
#   from yaw/pitch. So moving is smooth and looking has no delay.
extends CharacterBody3D

const SPEED := 4.0          # metres per second, a brisk walk
const JUMP := 4.5
const MOUSE_SENS := 0.003   # radians per pixel moved
const EYES := Vector3(0, 0.7, 0)
const RUN := 6.5            # sprinting (the monster hunts at 3.6)
const SNEAK := 1.8          # sneaking
const LOW := 0.15           # eye height while sneaking (standing: EYES.y)
const TIRE := 1.0 / 5.0     # stamina used per second of sprinting: 5 s from full
const REST := 1.0 / 8.0     # stamina back per second when not sprinting: 8 s to full
const SETTLE := 0.3         # ignore mouse for this long after start (stops the start-up jump)

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera := Camera3D.new()
var controls := preload("res://controls.gd").new()
var yaw := 0.0              # left/right, radians
var pitch := 0.0            # up/down, radians
var age := 0.0
var crank: Node             # crank.gd, set by main.gd: while cranking you walk slowly (crank.slow)
var sick := 0.0             # 0..1, set by health.gd: slower, and the view sways
var stamina := 1.0          # 0..1: breath for sprinting
var running := false        # read by crank.gd (noise) and fear.gd (breathing)
var sneaking := false       # read by crank.gd (noise) and monster.gd (sight)
var winded := false         # ran out: no sprinting until you got some breath back
var touch_run := false      # phone buttons (main.gd makes them)
var touch_sneak := false
var _eye := EYES.y


func _ready() -> void:
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = 0.3
	shape.shape.height = 1.8
	add_child(shape)

	camera.top_level = true
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)

	yaw = rotation.y
	var layer := CanvasLayer.new()   # draws the joystick and button on top of the 3D view
	layer.add_child(controls)
	add_child(layer)
	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if age > SETTLE:
			look(event.relative * MOUSE_SENS)
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED   # browsers only allow this after a click


func look(amount: Vector2) -> void:
	yaw -= amount.x
	pitch = clamp(pitch - amount.y, -1.5, 1.5)   # no looking past straight up/down


func _process(delta: float) -> void:
	age += delta
	look(controls.take_look(delta))
	# The camera goes where the smoothed body is, facing where we look.
	# Field of view: keep the *wider* view across the narrow side of the screen,
	# so a phone held upright doesn't look zoomed in.
	var screen := get_viewport().get_visible_rect().size
	camera.keep_aspect = Camera3D.KEEP_WIDTH if screen.y > screen.x else Camera3D.KEEP_HEIGHT
	_eye = lerp(_eye, LOW if sneaking else EYES.y, min(1.0, delta * 10.0))   # duck smoothly
	var at := get_global_transform_interpolated().origin + Vector3(0, _eye, 0)
	# Sick: the view sways slowly, more the sicker you are.
	var sway := Vector3(sin(age * 0.9) * 0.03, sin(age * 0.7) * 0.04, sin(age * 1.3) * 0.08) * sick
	camera.global_transform = Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0) + sway), at)


func _physics_process(delta: float) -> void:
	rotation.y = yaw   # the body faces where we look, so "forward" is the view direction

	if not is_on_floor():
		velocity.y -= gravity * delta
	elif controls.take_jump():
		velocity.y = JUMP

	# Which way to walk? x = right, y = back, -1..1 from keys, stick or touch.
	var dir := controls.move_vector()
	var move := transform.basis * Vector3(dir.x, 0, dir.y)
	var cranking: bool = crank != null and crank.cranking
	sneaking = (Input.is_action_pressed("sneak") or touch_sneak) and not cranking
	var want_run := (Input.is_action_pressed("sprint") or touch_run) and dir.length() > 0.1
	if stamina > 0.3:
		winded = false
	running = want_run and not sneaking and not cranking and not winded
	if running:
		stamina = max(0.0, stamina - TIRE * delta)
		winded = stamina == 0.0
	else:
		stamina = min(1.0, stamina + REST * delta)
	var base := RUN if running else SNEAK if sneaking else SPEED
	var speed: float = base * (crank.slow if crank else 1.0) * (1.0 - 0.4 * sick)
	velocity.x = move.x * speed
	velocity.z = move.z * speed
	move_and_slide()
