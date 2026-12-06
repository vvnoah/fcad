# player.gd — walk around in first person, with keys + mouse or touch.
#
#   Laptop:  W A S D walk · mouse look · Space jump · Esc frees the mouse
#   Phone:   left thumb = joystick · right thumb drag = look · JUMP button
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
const TOUCH_SENS := 0.006   # thumbs move fewer pixels, so turn faster
const EYES := Vector3(0, 0.7, 0)
const SETTLE := 0.3         # ignore mouse for this long after start (stops the start-up jump)

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera := Camera3D.new()
var touch := preload("res://touch.gd").new()
var yaw := 0.0              # left/right, radians
var pitch := 0.0            # up/down, radians
var age := 0.0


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
	layer.add_child(touch)
	add_child(layer)
	touch.visible = DisplayServer.is_touchscreen_available()   # only shown on touch screens
	if not touch.visible:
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
	look(touch.take_look() * TOUCH_SENS)
	# The camera goes where the smoothed body is, facing where we look.
	var at := get_global_transform_interpolated().origin + EYES
	camera.global_transform = Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0)), at)


func _physics_process(delta: float) -> void:
	rotation.y = yaw   # the body faces where we look, so "forward" is the view direction

	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_physical_key_pressed(KEY_SPACE) or touch.take_jump():
		velocity.y = JUMP

	# Which way to walk? x = right, y = back. Keys give -1/0/1, the joystick anything in between.
	var dir := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	dir = (dir + touch.move).limit_length(1.0)
	var move := transform.basis * Vector3(dir.x, 0, dir.y)
	velocity.x = move.x * SPEED
	velocity.z = move.z * SPEED
	move_and_slide()
