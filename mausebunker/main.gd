# main.gd — the first corridor of the Mäusebunker, built in code so the scene file stays tiny.
#
# For now: one long concrete corridor with doorways on both sides, nearly dark, a little fog,
# your flashlight, and one ceiling lamp far away that flickers. Everything here is a placeholder
# until the real floor plan comes from FreeCAD (same route as design/: draw → export → walk).
extends Node3D

const LENGTH := 40.0      # metres of corridor
const WIDTH := 3.0
const HEIGHT := 3.0
const DOOR_EVERY := 8.0   # a doorway on each side every 8 m
const DOOR := 1.2         # doorway width

var lamp := OmniLight3D.new()
var concrete := StandardMaterial3D.new()


func _ready() -> void:
	concrete.albedo_color = Color(0.42, 0.42, 0.4)   # grey, a bit dirty
	concrete.roughness = 1.0
	_add_darkness()
	_add_corridor()
	_add_lamp()
	_add_player()


func _add_darkness() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.05, 0.06, 0.07)   # barely enough to see shapes
	env.environment.fog_enabled = true
	env.environment.fog_light_color = Color(0.02, 0.02, 0.03)
	env.environment.fog_density = 0.08   # the far end disappears
	add_child(env)


func _add_corridor() -> void:
	_box(Vector3(WIDTH, 0.2, LENGTH), Vector3(0, -0.1, -LENGTH / 2))            # floor
	_box(Vector3(WIDTH, 0.2, LENGTH), Vector3(0, HEIGHT + 0.1, -LENGTH / 2))    # ceiling
	_box(Vector3(WIDTH, HEIGHT, 0.2), Vector3(0, HEIGHT / 2, -LENGTH))          # end wall
	# side walls: pieces of wall with a doorway gap between them
	for side in [-1, 1]:
		var z := 0.0
		while z < LENGTH:
			var piece: float = min(DOOR_EVERY - DOOR, LENGTH - z)
			_box(Vector3(0.2, HEIGHT, piece), Vector3(side * WIDTH / 2, HEIGHT / 2, -(z + piece / 2)))
			z += DOOR_EVERY


func _box(size: Vector3, at: Vector3) -> void:
	# Something to see (mesh) and something solid (collision), like the ground in design/.
	var body := StaticBody3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = size
	mesh.material_override = concrete
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(mesh)
	body.add_child(shape)
	body.position = at
	add_child(body)


func _add_lamp() -> void:
	lamp.position = Vector3(0, HEIGHT - 0.3, -LENGTH + 4)
	lamp.light_color = Color(0.75, 0.85, 1.0)   # cold tube light
	lamp.omni_range = 7.0
	add_child(lamp)


func _process(_delta: float) -> void:
	# Flicker: mostly on, sometimes a short dip. randf() is a new random number each frame.
	lamp.light_energy = 0.1 if randf() < 0.06 else 1.2


func _add_player() -> void:
	var player := preload("res://player.gd").new()
	player.position = Vector3(0, 1, -1)   # just inside, looking down the corridor
	add_child(player)
	# The flashlight hangs on the camera, so it points wherever you look.
	var torch := SpotLight3D.new()
	torch.spot_range = 14.0
	torch.spot_angle = 22.0
	torch.light_energy = 2.0
	torch.shadow_enabled = true
	player.camera.add_child(torch)
