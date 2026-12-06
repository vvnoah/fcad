# main.gd — builds the Mäusebunker from map.txt, the same way peukenneuker builds its house:
# one character = one block. Edit map.txt in any text editor, push, and the building changes.
#
#   #  wall          .  floor          S  where you start (looking west)
#   L  lamp (steady, dim)              F  lamp that flickers
#
# One map cell is CELL metres. Map x goes to 3D x, map y goes to 3D z (north = away, -z).
# To keep it fast on a phone, a row of walls next to each other becomes one long box,
# and floor and ceiling are laid in tiles of CHUNK x CHUNK cells.
extends Node3D

const MAP := "res://map.txt"
const CELL := 1.5         # metres per map cell: a 2-cell corridor is 3 m wide
const HEIGHT := 3.0       # floor to ceiling
const CHUNK := 6          # floor/ceiling tile size in cells (lamps only light nearby tiles)

var rows: PackedStringArray
var concrete := StandardMaterial3D.new()
var flicker: Array[OmniLight3D] = []


func _ready() -> void:
	rows = FileAccess.get_file_as_string(MAP).strip_edges(false, true).split("\n")
	concrete.albedo_color = Color(0.42, 0.42, 0.4)   # grey, a bit dirty
	concrete.roughness = 1.0
	_add_darkness()
	_add_walls()
	_add_floor_and_ceiling()
	_add_lamps_and_start()


func cell_at(x: int, y: int) -> String:
	if y < 0 or y >= rows.size() or x < 0 or x >= rows[y].length():
		return "#"   # outside the map counts as wall
	return rows[y][x]


func centre(x: float, y: float, height: float) -> Vector3:
	return Vector3((x + 0.5) * CELL, height, (y + 0.5) * CELL)


func _add_darkness() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.05, 0.06, 0.07)   # barely enough to see shapes
	env.environment.fog_enabled = true
	env.environment.fog_light_color = Color(0.02, 0.02, 0.03)
	env.environment.fog_density = 0.06   # far corridors disappear
	add_child(env)


func _add_walls() -> void:
	# Walk each row; every run of "#" next to each other becomes one box.
	for y in rows.size():
		var x := 0
		while x < rows[y].length():
			if rows[y][x] != "#":
				x += 1
				continue
			var start := x
			while x < rows[y].length() and rows[y][x] == "#":
				x += 1
			var run := x - start
			_box(Vector3(run * CELL, HEIGHT, CELL), centre(start + run / 2.0 - 0.5, y, HEIGHT / 2))


func _add_floor_and_ceiling() -> void:
	var width := 0
	for r in rows:
		width = max(width, r.length())
	for cy in range(0, rows.size(), CHUNK):
		for cx in range(0, width, CHUNK):
			var size := Vector3(CHUNK * CELL, 0.2, CHUNK * CELL)
			var mid := Vector3((cx + CHUNK / 2.0) * CELL, 0, (cy + CHUNK / 2.0) * CELL)
			_box(size, mid + Vector3(0, -0.1, 0))              # floor
			_box(size, mid + Vector3(0, HEIGHT + 0.1, 0))      # ceiling


func _box(size: Vector3, at: Vector3) -> void:
	# Something to see (mesh) and something solid (collision).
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


func _add_lamps_and_start() -> void:
	for y in rows.size():
		for x in rows[y].length():
			match rows[y][x]:
				"L": _lamp(x, y, false)
				"F": _lamp(x, y, true)
				"S": _add_player(centre(x, y, 1.0))


func _lamp(x: int, y: int, flickers: bool) -> void:
	var light := OmniLight3D.new()
	light.position = centre(x, y, HEIGHT - 0.3)
	light.light_color = Color(0.75, 0.85, 1.0)   # cold tube light
	light.omni_range = 8.0
	light.light_energy = 0.7
	add_child(light)
	var tube := MeshInstance3D.new()               # the tube itself, glowing
	tube.mesh = BoxMesh.new()
	tube.mesh.size = Vector3(1.0, 0.05, 0.12)
	var glow := StandardMaterial3D.new()
	glow.emission_enabled = true
	glow.emission = light.light_color
	tube.material_override = glow
	tube.position = centre(x, y, HEIGHT - 0.03)
	add_child(tube)
	if flickers:
		flicker.append(light)


func _process(_delta: float) -> void:
	# Flicker: mostly on, sometimes a short dip. randf() is a new random number each frame.
	for light in flicker:
		light.light_energy = 0.05 if randf() < 0.06 else 1.2


func _add_player(at: Vector3) -> void:
	var player := preload("res://player.gd").new()
	player.position = at
	player.rotation.y = PI / 2   # look west (player.gd starts its view from this)
	add_child(player)
	# The flashlight hangs on the camera, so it points wherever you look.
	var torch := SpotLight3D.new()
	torch.spot_range = 14.0
	torch.spot_angle = 22.0
	torch.light_energy = 2.0
	torch.shadow_enabled = true
	player.camera.add_child(torch)
