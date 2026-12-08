# main.gd — builds the Mäusebunker from map.txt, the same way peukenneuker builds its house:
# one character = one block. Edit map.txt in any text editor, push, and the building changes.
#
#   #  wall          .  floor          S  where you start (looking west)
#   L  lamp (steady, dim)              F  lamp that flickers
#   ,  outside: floor without a ceiling (the courtyard)
#   P  lamp post outside, flickering
#   M  where the monster starts (monster.gd)
#   +  medicine        E  the way out (health.gd: you get sicker the longer you stay)
#   T  lab table       R  rack of animal cages       C  locker   (furniture.gd)
#
# The flashlight runs on a hand-crank battery (crank.gd); cranking makes noise the monster hears.
#
# Concrete texture, water streaks, stains and room signs are in grime.gd.
# The sun, sky and hour are in daynight.gd; the test command line (time set day) in console.gd.
#
# One map cell is CELL metres. Map x goes to 3D x, map y goes to 3D z (north = away, -z).
# To keep it fast on a phone, a row of walls (or of ceiling) next to each other becomes one long
# box, and the floor is laid in tiles of CHUNK x CHUNK cells.
extends Node3D

const MAP := "res://map.txt"
const CELL := 1.5         # metres per map cell: a 2-cell corridor is 3 m wide
const HEIGHT := 3.0       # floor to ceiling
const CHUNK := 6          # floor tile size in cells (lamps only light nearby tiles)
const OUTSIDE := ",P"     # map characters with open sky above

var rows: PackedStringArray
var concrete := StandardMaterial3D.new()
var peace_lamps: Array = []            # peace: [light, tube glow, day colour, day energy]; night.gd dims them at night
var night: Node                      # peace only: stars, fireflies, night-lights (night.gd)
var floor_material := concrete         # peace: a warm terracotta floor of its own (_peaceful_colours)
var flicker: Array[OmniLight3D] = []
var daynight := preload("res://daynight.gd").new()
var crank := preload("res://crank.gd").new()
var player: CharacterBody3D
var _monsters: Array[Vector2i] = []   # where M stands in map.txt; placed after the player exists
var _medicine: Array[Vector2i] = []   # + in map.txt
var _exits: Array[Vector2i] = []      # E in map.txt
var health := preload("res://health.gd").new()
var sound := preload("res://sound.gd").new()   # how sound travels: corridors, walls, echo
var fear := preload("res://fear.gd").new()     # your own heartbeat and breathing
var monsters: Array[Node] = []
var keys := preload("res://keys.gd").new()     # Esc / ⚙: choose your own keys
var _caught := false
var console := preload("res://console.gd").new()
var grime := preload("res://grime.gd").new()   # concrete texture, water streaks, stains, room signs
var furniture := preload("res://furniture.gd").new()   # T R C in map.txt: tables, cage racks, lockers
var tree_nodes: Array[Node3D] = []     # peace: the tree, shown by day
var camera_nodes: Array[Node3D] = []   # peace: the camera pole, shown by night
var _camera_heads: Array[Node3D] = []  # the part that turns and looks around
var _camera_dots: Array[OmniLight3D] = []
var _time := 0.0

# Peaceful mode: daylight, warm steady lamps, and a tree instead of the lamp post.
# Switch it with the ☀ button or by typing "peace"; on the web also with ?peace in the address.
# static = it stays when the scene reloads (get_tree().reload_current_scene()).
static var peaceful := false
static var _asked_url := false


func _ready() -> void:
	if not _asked_url and OS.has_feature("web"):   # once: ?peace in the address, or else the mode chosen last time
		_asked_url = true
		var address := str(JavaScriptBridge.eval("location.search"))
		peaceful = address.contains("peace") or (not address.contains("normal") and _saved_mode() == "peaceful")
	daynight.peaceful = peaceful
	preload("res://ui.gd").use_style(peaceful)   # first: every button and meter built below takes its colours
	rows = FileAccess.get_file_as_string(MAP).strip_edges(false, true).split("\n")
	concrete.albedo_color = Color(0.42, 0.42, 0.4)   # grey, a bit dirty
	concrete.roughness = 1.0
	if peaceful:
		_peaceful_colours()
	add_child(daynight)
	sound.main = self
	add_child(sound)
	_add_walls()
	if peaceful:
		_add_paint()
	_add_floor()
	_add_ceiling()
	grime.main = self
	add_child(grime)
	furniture.main = self
	add_child(furniture)
	if peaceful:
		_add_garden()
	_add_lamps_and_start()
	keys.main = self
	add_child(keys)                              # last: every action exists by now


func cell_at(x: int, y: int) -> String:
	if y < 0 or y >= rows.size() or x < 0 or x >= rows[y].length():
		return "#"   # outside the map counts as wall
	return rows[y][x]


func centre(x: float, y: float, height: float) -> Vector3:
	return Vector3((x + 0.5) * CELL, height, (y + 0.5) * CELL)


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


func _add_floor() -> void:
	var width := 0
	for r in rows:
		width = max(width, r.length())
	for cy in range(0, rows.size(), CHUNK):
		for cx in range(0, width, CHUNK):
			var size := Vector3(CHUNK * CELL, 0.2, CHUNK * CELL)
			var mid := Vector3((cx + CHUNK / 2.0) * CELL, 0, (cy + CHUNK / 2.0) * CELL)
			_box(size, mid + Vector3(0, -0.1, 0), floor_material)


func _add_ceiling() -> void:
	# Like the walls: every run of cells that are not outside gets one long ceiling box.
	for y in rows.size():
		var x := 0
		while x < rows[y].length():
			if rows[y][x] in OUTSIDE:
				x += 1
				continue
			var start := x
			while x < rows[y].length() and not rows[y][x] in OUTSIDE:
				x += 1
			var run := x - start
			_box(Vector3(run * CELL, 0.2, CELL), centre(start + run / 2.0 - 0.5, y, HEIGHT + 0.1))


# --- peace: a whitewashed bunker with a painted band, like an old school ---------------------------
## Warm white walls and ceiling, a terracotta floor. grime.gd puts the concrete grain on both, softer in peace.
func _peaceful_colours() -> void:
	concrete.albedo_color = Color(0.98, 0.96, 0.91)     # whitewash, a touch warm
	floor_material = StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.78, 0.5, 0.36) # terracotta
	floor_material.roughness = 0.85


## The bottom 1.2 m of every wall painted mint green, with a thin sunny-yellow stripe on top.
## One box per wall run, 1 cm proud of the wall so it covers it; all of them in two MultiMeshes (2 draws).
const PAINT_HEIGHT := 1.2
const STRIPE_HEIGHT := 0.07
func _add_paint() -> void:
	var bands: Array[Transform3D] = []
	var stripes: Array[Transform3D] = []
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
			var middle := centre(start + run / 2.0 - 0.5, y, 0)
			var width := Vector3(run * CELL + 0.02, 1, CELL + 0.02)     # a unit box stretched to the run
			bands.append(Transform3D(Basis.from_scale(width * Vector3(1, PAINT_HEIGHT, 1)),
				middle + Vector3(0, PAINT_HEIGHT / 2, 0)))
			stripes.append(Transform3D(Basis.from_scale(width * Vector3(1.001, STRIPE_HEIGHT, 1.001)),
				middle + Vector3(0, PAINT_HEIGHT + STRIPE_HEIGHT / 2, 0)))
	_paint_layer(bands, Color(0.58, 0.87, 0.72))     # mint
	_paint_layer(stripes, Color(1.0, 0.82, 0.25))    # sunny yellow


func _paint_layer(boxes: Array[Transform3D], colour: Color) -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.roughness = 0.6                            # gloss paint: catches the lamp light a little
	var mesh := BoxMesh.new()
	mesh.material = paint
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = boxes.size()
	for i in boxes.size():
		many.set_instance_transform(i, boxes[i])
	var drawn := MultiMeshInstance3D.new()
	drawn.name = "Paint"                             # tests tell it apart from the flowers by this name
	drawn.multimesh = many
	add_child(drawn, true)                           # true: the second one becomes "Paint2"


func _box(size: Vector3, at: Vector3, material: Material = concrete) -> void:
	# Something to see (mesh) and something solid (collision).
	var body := StaticBody3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = size
	mesh.material_override = material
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
				"P":
					if peaceful:
						_tree(x, y)          # by day
						_camera_pole(x, y)   # by night, in the same spot
					else:
						_lamp_post(x, y)
				"S": _add_player(centre(x, y, 1.0))
				"M": _monsters.append(Vector2i(x, y))
				"+": _medicine.append(Vector2i(x, y))
				"E": _exits.append(Vector2i(x, y))
	if not peaceful:             # in peace nothing hunts you
		for m in _monsters:
			_add_monster(m.x, m.y)
	health.main = self
	add_child(health)
	fear.main = self
	add_child(fear)
	for m in _medicine:
		health.add_medicine(centre(m.x, m.y, 0.0))
	for e in _exits:
		health.add_exit(centre(e.x, e.y, 0.0))


func _lamp(x: int, y: int, flickers: bool) -> void:
	var light := OmniLight3D.new()
	light.position = centre(x, y, HEIGHT - 0.3)
	light.light_color = Color(1.0, 0.93, 0.82) if peaceful else Color(0.75, 0.85, 1.0)   # warm, or cold tube light
	light.omni_range = 10.0 if peaceful else 8.0
	light.light_energy = 1.4 if peaceful else 0.7    # peace: bright, friendly rooms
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
	if peaceful:
		peace_lamps.append([light, glow, light.light_color, light.light_energy])
	if flickers and not peaceful:   # in peace nothing flickers
		flicker.append(light)


func _lamp_post(x: int, y: int) -> void:
	# A thin pole with a flickering lamp on top, out in the courtyard.
	var pole := MeshInstance3D.new()
	pole.mesh = CylinderMesh.new()
	pole.mesh.top_radius = 0.05
	pole.mesh.bottom_radius = 0.07
	pole.mesh.height = 3.2
	pole.material_override = concrete
	pole.position = centre(x, y, 1.6)
	add_child(pole)
	var light := OmniLight3D.new()
	light.position = centre(x, y, 3.0)
	light.light_color = Color(1.0, 0.75, 0.45)   # old orange street lamp
	light.omni_range = 9.0
	add_child(light)
	flicker.append(light)


func _tree(x: int, y: int) -> void:
	# Where the lamp post stands, a tree grows: a trunk you bump into, and a crown of green balls.
	# Everything hangs under one node, so day and night can show or hide the tree in one go.
	var tree := Node3D.new()
	add_child(tree)
	tree_nodes.append(tree)
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.36, 0.25, 0.16)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.22
	trunk.bottom_radius = 0.35
	trunk.height = 3.0
	var body := StaticBody3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = trunk
	mesh.material_override = bark
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = 0.35
	shape.shape.height = 3.0
	body.add_child(mesh)
	body.add_child(shape)
	body.position = centre(x, y, 1.5)
	tree.add_child(body)
	var leaves := StandardMaterial3D.new()
	leaves.albedo_color = Color(0.3, 0.55, 0.22)
	leaves.roughness = 0.9
	# (offset from the top of the trunk, radius): a few overlapping balls look like a crown
	for ball in [[Vector3(0, 1.2, 0), 1.9], [Vector3(1.1, 0.7, 0.4), 1.3],
			[Vector3(-1.0, 0.8, -0.5), 1.4], [Vector3(0.3, 0.6, -1.1), 1.2], [Vector3(-0.4, 0.5, 1.1), 1.2]]:
		var crown := MeshInstance3D.new()
		crown.mesh = SphereMesh.new()
		crown.mesh.radius = ball[1]
		crown.mesh.height = ball[1] * 2
		crown.material_override = leaves
		crown.position = centre(x, y, 3.0) + ball[0]
		tree.add_child(crown)


# --- the garden (peaceful mode only) -------------------------------------------------------------
# Grass over the courtyard floor, hedges along its walls, and flowers scattered in the grass.

func _add_garden() -> void:
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.22, 0.42, 0.15)   # meadow green, not neon in the sun
	grass.roughness = 1.0
	var hedge := StandardMaterial3D.new()
	hedge.albedo_color = Color(0.17, 0.36, 0.15)
	hedge.roughness = 1.0
	# Grass: like the ceiling, one long strip per run of outside cells in a row, just above the floor.
	for y in rows.size():
		var x := 0
		while x < rows[y].length():
			if not rows[y][x] in OUTSIDE:
				x += 1
				continue
			var start := x
			while x < rows[y].length() and rows[y][x] in OUTSIDE:
				x += 1
			var strip := MeshInstance3D.new()   # only to see, not solid: you walk through it like a carpet
			strip.mesh = BoxMesh.new()
			strip.mesh.size = Vector3((x - start) * CELL, 0.02, CELL)
			strip.material_override = grass
			strip.position = centre(start + (x - start) / 2.0 - 0.5, y, 0.01)
			add_child(strip)
	# Hedges: where grass meets a wall, a low green hedge stands against it.
	# Walls to the north/south of grass: runs along a row; to the west/east: runs along a column.
	const DEEP := 0.6     # how far the hedge sticks out from the wall
	const TALL := 1.4
	for side in [Vector2i(0, -1), Vector2i(0, 1)]:
		for y in rows.size():
			var x := 0
			while x < rows[y].length():
				if not _hedge_here(x, y, side):
					x += 1
					continue
				var start := x
				while _hedge_here(x, y, side):
					x += 1
				var at := centre(start + (x - start) / 2.0 - 0.5, y, TALL / 2)
				at.z += side.y * (CELL - DEEP) / 2       # pushed against the wall
				_box(Vector3((x - start) * CELL, TALL, DEEP), at, hedge)
	for side in [Vector2i(-1, 0), Vector2i(1, 0)]:
		for x in rows[0].length():
			var y := 0
			while y < rows.size():
				if not _hedge_here(x, y, side):
					y += 1
					continue
				var start := y
				while _hedge_here(x, y, side):
					y += 1
				var at := centre(x, start + (y - start) / 2.0 - 0.5, TALL / 2)
				at.x += side.x * (CELL - DEEP) / 2
				_box(Vector3(DEEP, TALL, (y - start) * CELL), at, hedge)
	_add_flowers()
	var birds := preload("res://birds.gd").new()   # birdsong, made in code (and crickets at night)
	birds.main = self
	add_child(birds)
	night = preload("res://night.gd").new()        # stars, fireflies, amber night-lights
	night.main = self
	add_child(night)


func _hedge_here(x: int, y: int, side: Vector2i) -> bool:
	"""Is (x, y) grass with a wall on that side?"""
	return cell_at(x, y) in OUTSIDE and cell_at(x + side.x, y + side.y) == "#"


func _add_flowers() -> void:
	# Hundreds of little flowers in one MultiMesh: one mesh drawn many times, cheap on a phone.
	# The same seed every time, so the flowers stand in the same places each visit.
	const COLOURS := [Color(1, 1, 1), Color(1.0, 0.85, 0.2), Color(0.95, 0.5, 0.7),
		Color(0.65, 0.5, 0.95), Color(0.95, 0.3, 0.25)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var spots: Array[Vector3] = []
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] != ",":
				continue
			for i in rng.randi_range(0, 3):     # 0 to 3 flowers per cell
				var at := centre(x + rng.randf_range(-0.4, 0.4), y + rng.randf_range(-0.4, 0.4), 0.12)
				if _clear_of_hedges(at) and not _near_tree(at):
					spots.append(at)
	var head := SphereMesh.new()
	head.radius = 0.07
	head.height = 0.07       # flattened: a little flower head
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true   # each flower takes its colour from the MultiMesh
	head.material = paint
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = head
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, Transform3D(Basis(), spots[i]))
		many.set_instance_color(i, COLOURS[rng.randi() % COLOURS.size()])
	var flowers := MultiMeshInstance3D.new()
	flowers.multimesh = many
	flowers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # shadows made them look like floating coins
	add_child(flowers)
	# A thin green stem under each head, the same way (a second MultiMesh).
	var stem := CylinderMesh.new()
	stem.top_radius = 0.008
	stem.bottom_radius = 0.012
	stem.height = 0.12
	var green := StandardMaterial3D.new()
	green.albedo_color = Color(0.2, 0.45, 0.15)
	stem.material = green
	var stems := MultiMesh.new()
	stems.transform_format = MultiMesh.TRANSFORM_3D
	stems.mesh = stem
	stems.instance_count = spots.size()
	for i in spots.size():
		stems.set_instance_transform(i, Transform3D(Basis(), spots[i] - Vector3(0, 0.06, 0)))
	var stalks := MultiMeshInstance3D.new()
	stalks.multimesh = stems
	stalks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stalks)


func _near_tree(at: Vector3) -> bool:
	"""Within a metre of a tree (P in the map)? No flowers growing into the trunk."""
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "P" and at.distance_to(centre(x, y, at.y)) < 1.0:
				return true
	return false


func _clear_of_hedges(at: Vector3) -> bool:
	"""Not inside a hedge: the 4 points 0.7 m around it are all on grass (not wall)."""
	for d in [Vector3(0.7, 0, 0), Vector3(-0.7, 0, 0), Vector3(0, 0, 0.7), Vector3(0, 0, -0.7)]:
		var p: Vector3 = at + d
		if cell_at(int(p.x / CELL), int(p.z / CELL)) == "#":
			return false
	return true


func _camera_pole(x: int, y: int) -> void:
	# At night the tree is gone and a security camera on a tall pole stands there instead.
	# The camera head slowly turns left and right, and a little red light blinks on it.
	var pole := Node3D.new()
	pole.position = centre(x, y, 0.0)
	add_child(pole)
	camera_nodes.append(pole)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.3, 0.32, 0.34)
	metal.metallic = 0.6
	var post := MeshInstance3D.new()
	post.mesh = CylinderMesh.new()
	post.mesh.top_radius = 0.06
	post.mesh.bottom_radius = 0.09
	post.mesh.height = 4.5
	post.material_override = metal
	post.position.y = 2.25
	pole.add_child(post)
	var head := Node3D.new()            # turns around the top of the pole
	head.position.y = 4.4
	pole.add_child(head)
	_camera_heads.append(head)
	var arm := MeshInstance3D.new()      # a short arm out from the pole
	arm.mesh = BoxMesh.new()
	arm.mesh.size = Vector3(0.06, 0.06, 0.45)
	arm.material_override = metal
	arm.position.z = -0.22
	head.add_child(arm)
	var housing := MeshInstance3D.new()  # the camera itself: a white box, tilted down a bit
	housing.mesh = BoxMesh.new()
	housing.mesh.size = Vector3(0.22, 0.2, 0.5)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.85, 0.85, 0.82)
	housing.material_override = white
	housing.position = Vector3(0, -0.08, -0.55)
	housing.rotation_degrees.x = -15
	head.add_child(housing)
	var lens := MeshInstance3D.new()
	lens.mesh = CylinderMesh.new()
	lens.mesh.top_radius = 0.07
	lens.mesh.bottom_radius = 0.07
	lens.mesh.height = 0.04
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.05, 0.05, 0.08)
	glass.metallic = 1.0
	glass.roughness = 0.1
	lens.material_override = glass
	lens.rotation_degrees.x = 90
	lens.position = Vector3(0, 0, -0.26)
	housing.add_child(lens)
	var dot := OmniLight3D.new()          # the red "recording" light
	dot.light_color = Color(1, 0.1, 0.1)
	dot.omni_range = 0.8
	dot.position = Vector3(0.08, 0.12, -0.2)
	housing.add_child(dot)
	_camera_dots.append(dot)
	var bulb := MeshInstance3D.new()
	bulb.mesh = SphereMesh.new()
	bulb.mesh.radius = 0.025
	bulb.mesh.height = 0.05
	var red := StandardMaterial3D.new()
	red.emission_enabled = true
	red.emission = Color(1, 0.1, 0.1)
	bulb.material_override = red
	bulb.position = dot.position
	housing.add_child(bulb)


## Day or night: show the tree or the camera pole. Below this much daylight it counts as night.
const NIGHT_BELOW := 0.25

func _day_or_night(delta: float) -> void:
	var night: bool = daynight.daylight < NIGHT_BELOW
	for t in tree_nodes:
		t.visible = not night
		for body in t.get_children():
			if body is StaticBody3D:          # the trunk only stops you when the tree is there
				body.get_child(1).disabled = night
	for c in camera_nodes:
		c.visible = night
	_time += delta
	for h in _camera_heads:                   # look slowly left and right, 70° each way
		h.rotation.y = sin(_time * 0.35) * deg_to_rad(70)
	for d in _camera_dots:                    # blink once a second
		d.visible = fmod(_time, 1.0) < 0.5
		d.get_parent().get_child(2).visible = d.visible


## Switch peaceful mode and build the bunker again (typing "peace").
func toggle_peace() -> void:
	set_peaceful(not peaceful)


## Peaceful or normal (the ⚙ menu, or typing "peaceful" / "normal"). Remembered for next time.
## Changing builds the bunker again; choosing the mode you're already in does nothing.
const SETTINGS := "user://settings.cfg"
func set_peaceful(yes: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("game", "mode", "peaceful" if yes else "normal")
	cfg.save(SETTINGS)
	if yes == peaceful:
		return
	peaceful = yes
	get_tree().paused = false                    # the menu paused the game; the new bunker should run
	get_tree().reload_current_scene()


static func _saved_mode() -> String:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) != OK:
		return "normal"
	return cfg.get_value("game", "mode", "normal")


func _process(_delta: float) -> void:
	if peaceful:
		_day_or_night(_delta)
	# Flicker: mostly on, sometimes a short dip. randf() is a new random number each frame.
	for light in flicker:
		light.light_energy = 0.05 if randf() < 0.06 else 1.2


func _add_player(at: Vector3) -> void:
	player = preload("res://player.gd").new()
	player.position = at
	player.rotation.y = PI / 2   # look west (player.gd starts its view from this)
	add_child(player)
	# The flashlight hangs on the camera, so it points wherever you look.
	var torch := SpotLight3D.new()
	torch.spot_range = 14.0
	torch.spot_angle = 22.0
	torch.light_energy = 2.0
	torch.shadow_enabled = not peaceful   # in daylight its shadows only drew rings on the tree
	if peaceful:                          # a warm torch with a soft edge, not a hard white disc
		torch.light_color = Color(1.0, 0.9, 0.75)
		torch.spot_angle_attenuation = 2.5
	player.camera.add_child(torch)
	crank.torch = torch          # the crank battery decides how bright it is (crank.gd)
	crank.player = player
	player.crank = crank         # cranking slows you down (player.gd)
	add_child(crank)
	console.daynight = daynight
	console.player = player
	add_child(console)


func _add_monster(x: int, y: int) -> void:
	var monster := preload("res://monster.gd").new()
	monster.main = self
	monster.position = centre(x, y, 1.1)
	monsters.append(monster)
	add_child(monster)


## The monster reached you.
func caught() -> void:
	end("Je bent gepakt", Color(0.25, 0, 0, 0.7))


## The end of a try (caught, collapsed or escaped): everything stops, one line, and after
## 3 seconds you start again.
func end(text_shown: String, colour: Color) -> void:
	if _caught:
		return
	_caught = true
	for n in get_children():
		if n is CharacterBody3D:
			n.set_physics_process(false)
	var layer := CanvasLayer.new()
	var dark := ColorRect.new()
	dark.color = colour
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dark)
	var text := Label.new()
	text.text = text_shown
	text.add_theme_font_size_override("font_size", 48)
	text.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	layer.add_child(text)
	add_child(layer)
	await get_tree().create_timer(3.0).timeout
	get_tree().reload_current_scene()
