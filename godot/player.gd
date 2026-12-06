# player.gd — walk around in first person.
#
#   W A S D  walk        mouse  look around
#   Space    jump        Esc    free the mouse (click to grab it again)
#
# Keys are read directly, so no input settings are needed yet.
# Touch controls for the phone come later.
extends CharacterBody3D

const SPEED := 4.0          # metres per second, a brisk walk
const JUMP := 4.5
const MOUSE_SENS := 0.003   # radians per pixel moved

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera := Camera3D.new()


func _ready() -> void:
	# The body: a capsule about as big as a person.
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = 0.3
	shape.shape.height = 1.8
	add_child(shape)

	camera.position.y = 0.7   # eyes near the top of the capsule
	add_child(camera)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENS)                    # turn the body left/right
		camera.rotate_x(-event.relative.y * MOUSE_SENS)             # tilt only the head up/down
		camera.rotation.x = clamp(camera.rotation.x, -1.5, 1.5)    # no looking past straight up/down
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_physical_key_pressed(KEY_SPACE):
		velocity.y = JUMP

	# Which way do the keys point? x = right, y = back.
	var dir := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	# Turn that into a direction in the world, relative to where we're facing.
	var move := (transform.basis * Vector3(dir.x, 0, dir.y)).normalized()
	velocity.x = move.x * SPEED
	velocity.z = move.z * SPEED
	move_and_slide()
