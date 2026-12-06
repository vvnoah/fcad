# main.gd — builds the whole test world in code, so the scene file stays tiny.
#
# It loads every OBJ in res://models/ (made by scripts/export.sh),
# gives each one solid walls, and drops a player in front of them.
# Add a new design, export it, and it shows up here without editing this file.
extends Node3D

const MODELS_DIR := "res://models/"


func _ready() -> void:
	_add_sky_and_light()
	_add_ground()
	_add_models()
	_add_player()


func _add_sky_and_light() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = Sky.new()
	env.environment.sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)   # tilted down, from the side
	sun.shadow_enabled = true
	add_child(sun)


func _add_ground() -> void:
	# A big flat box: something to see (mesh) and something to stand on (collision).
	var ground := StaticBody3D.new()
	var size := Vector3(100, 1, 100)

	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = size
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.35, 0.55, 0.3)
	mesh.material_override = grass

	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size

	ground.add_child(mesh)
	ground.add_child(shape)
	ground.position.y = -0.5   # top of the box sits at y = 0
	add_child(ground)


func _add_models() -> void:
	# list_directory also works after exporting the game, unlike plain DirAccess.
	for file in ResourceLoader.list_directory(MODELS_DIR):
		if not file.ends_with(".obj"):
			continue
		var model := MeshInstance3D.new()
		model.name = file.get_basename()
		model.mesh = load(MODELS_DIR + file)
		var stone := StandardMaterial3D.new()
		stone.albedo_color = Color(0.85, 0.82, 0.76)
		model.material_override = stone
		add_child(model)
		# Turn the triangles into a solid you can't walk through.
		model.create_trimesh_collision()
		print("loaded model: ", file)


func _add_player() -> void:
	var player := preload("res://player.gd").new()
	player.position = Vector3(0, 1, 9)   # 9 m in front of the origin, facing it
	add_child(player)
