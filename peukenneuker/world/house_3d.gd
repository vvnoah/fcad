class_name House3D
extends SubViewportContainer
## The house in 3D, built from the same text map as the 2D view (main.world).
## Like map_view.gd it only shows: the game rules stay in main.gd.
##
## One map character = one 1 x 1 block. Map x goes to 3D x, map y goes to 3D z,
## so north (up on the 2D map) is away from the camera.
## Every frame it compares the map with what it built and rebuilds only the cells
## that changed: a butt picked up, a door opened, the kitchen light switched on.
## Colours come from map_view.color_at(), so 2D and 3D always agree (dark stays dark).

const WALL_H := 1.2       # low "cut-away" walls, so the camera can see over them
const HEIGHTS := {"#": WALL_H, "|": WALL_H, "D": 0.9, "T": 0.75, "h": 0.45, "B": 0.55}
const SILL := 0.45        # windows: wall up to here, glass up to GLASS_TOP, wall above
const GLASS_TOP := 1.0
const CAMERA_OFFSET := Vector3(0, 13, 6)    # above and a bit behind (south of) you, facing north
const FOLLOW := 6.0       # how quickly the camera catches up; higher = tighter

var main: Node            # the game (main.gd): world, room, player, facing, map_view
var viewport := SubViewport.new()
var level := Node3D.new() # all the map blocks live under here
var built := {}           # Vector2i -> {"key": what it shows, "node": its Node3D}
var camera := Camera3D.new()
var you := Node3D.new()
var pointer := MeshInstance3D.new()
var sun := DirectionalLight3D.new()
var env := Environment.new()
var lamps := {}           # Light (from the room) -> {"glow": OmniLight3D, "bulb": MeshInstance3D}
var _materials := {}      # Color -> material, so equal colours share one


func _ready() -> void:
	stretch = true                                   # the 3D view fills this control
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport.own_world_3d = true
	add_child(viewport)
	viewport.add_child(level)
	_add_light_and_sky()
	_add_you()
	_add_room_things()
	camera.fov = 50
	viewport.add_child(camera)
	sync()
	_place_camera(1.0)   # start in place, not flying in


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return   # 2D view: nothing to update
	sync()
	_place_camera(delta)


# ------------------------------------------------------------------ the map

## Rebuild every cell whose character or colour changed since last time.
func sync() -> void:
	for y in main.world.size():
		for x in main.world[y].size():
			var cell := Vector2i(x, y)
			var c: String = main.world[y][x]
			var lit: bool = main.room.is_lit(cell)
			var key := [c, main.map_view.color_at(cell), lit]
			var old: Dictionary = built.get(cell, {})
			if old.get("key") == key:
				continue
			if old.has("node"):
				old["node"].queue_free()
			var node := _build_cell(cell, c, key[1], lit)
			if node:
				level.add_child(node)
			built[cell] = {"key": key, "node": node}
	_update_lamps()
	_update_daylight()


func _build_cell(cell: Vector2i, c: String, color: Color, lit: bool) -> Node3D:
	if c == " ":
		return null   # outside the house and the court: nothing there
	var node := Node3D.new()
	node.position = Vector3(cell.x + 0.5, 0, cell.y + 0.5)   # centre of the cell
	match c:
		"-":   # window: wall, glass, wall
			var wall: Color = MapView.COLORS["#"]
			_box(node, 0.0, SILL, wall)
			_box(node, SILL, GLASS_TOP, Color(MapView.COLORS["-"], 0.45))
			_box(node, GLASS_TOP, WALL_H, wall)
		"o", "!":   # a person or a butt, standing on the floor
			_box(node, -0.05, 0.0, color)
			if lit:   # like in 2D: you can't see them in the dark
				if c == "o":
					_capsule(node, 0.28, 1.3, MapView.PERSON)
				else:
					var butt := _box(node, 0.0, 0.06, MapView.BUTT)
					butt.scale = Vector3(0.45, 1, 0.12)
		_:
			if HEIGHTS.has(c):
				_box(node, 0.0, HEIGHTS[c], color)    # walls, doors, furniture
			else:
				_box(node, -0.05, 0.0, color)         # floor: court, carpet, open door
	return node


# ------------------------------------------------------------------ you

func _add_you() -> void:
	_capsule(you, 0.3, 1.2, MapView.YOU)
	var cone := CylinderMesh.new()       # a flat arrowhead on the floor, like the 2D pointer
	cone.top_radius = 0.0
	cone.bottom_radius = 0.22
	cone.height = 0.4
	cone.radial_segments = 3
	pointer.mesh = cone
	pointer.material_override = _material(MapView.FACING)
	pointer.rotation_degrees.x = -90     # lie down, tip pointing north
	var arm := Node3D.new()              # turns around you; the pointer sits at its end
	arm.name = "Arm"
	arm.add_child(pointer)
	pointer.position = Vector3(0, 0.05, -0.75)
	you.add_child(arm)
	viewport.add_child(you)


func _place_camera(delta: float) -> void:
	you.position = Vector3(main.player.x, 0, main.player.y)
	var arm: Node3D = you.get_node("Arm")
	var dir := Vector2(main.DIRECTIONS[main.facing])
	var target_yaw := atan2(-dir.x, -dir.y)            # north = 0, turning like a clock
	arm.rotation.y = lerp_angle(arm.rotation.y, target_yaw, minf(1.0, delta * 15.0))
	var want := you.position + CAMERA_OFFSET
	camera.position = camera.position.lerp(want, minf(1.0, delta * FOLLOW))
	camera.look_at(camera.position - CAMERA_OFFSET + Vector3(0, 0.6, 0))   # always the same angle


# ------------------------------------------------------------------ light

func _add_light_and_sky() -> void:
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#141a17")             # the same dark as the 2D background
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.8)
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	viewport.add_child(world_env)
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.shadow_enabled = true
	viewport.add_child(sun)


## Bright by day, dimmer and bluer after bedtime.
func _update_daylight() -> void:
	var evening := clampf((main.minutes - main.BEDTIME + 60.0) / 120.0, 0.0, 1.0)
	sun.light_energy = lerpf(0.45, 0.15, evening)
	sun.light_color = Color.WHITE.lerp(Color(0.6, 0.7, 1.0), evening)
	env.ambient_light_energy = lerpf(0.35, 0.15, evening)


## Lamps and switches from the room scene (world/rooms/*.tscn) get a 3D look too.
func _add_room_things() -> void:
	for thing in main.room.get_children():
		var spot := Vector3(thing.cell.x + 0.5, 0, thing.cell.y + 0.5)
		if thing is Light:
			var bulb := _sphere(0.15)
			bulb.position = spot + Vector3(0, 1.4, 0)
			var glow := OmniLight3D.new()
			glow.position = spot + Vector3(0, 1.3, 0)
			glow.omni_range = thing.radius
			glow.light_color = Color(1, 0.9, 0.6)
			viewport.add_child(bulb)
			viewport.add_child(glow)
			lamps[thing] = {"glow": glow, "bulb": bulb}
		else:   # a switch: a small plate at hand height
			var plate := MeshInstance3D.new()
			plate.mesh = BoxMesh.new()
			plate.mesh.size = Vector3(0.25, 0.3, 0.25)
			plate.material_override = _material(Color("#e6e2d6"))
			plate.position = spot + Vector3(0, 1.0, 0)
			viewport.add_child(plate)


func _update_lamps() -> void:
	for lamp in lamps:
		var parts: Dictionary = lamps[lamp]
		parts["glow"].visible = lamp.is_on
		parts["bulb"].material_override = _material(Color("#f5d76e") if lamp.is_on else Color("#6c706c"), lamp.is_on)


# ------------------------------------------------------------------ building blocks

## A box filling the cell from height `bottom` to `top`.
func _box(parent: Node3D, bottom: float, top: float, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = Vector3(1, top - bottom, 1)
	mesh.position.y = (bottom + top) / 2
	mesh.material_override = _material(color)
	parent.add_child(mesh)
	return mesh


func _capsule(parent: Node3D, radius: float, height: float, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = CapsuleMesh.new()
	mesh.mesh.radius = radius
	mesh.mesh.height = height
	mesh.position.y = height / 2
	mesh.material_override = _material(color)
	parent.add_child(mesh)
	return mesh


func _sphere(radius: float) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = SphereMesh.new()
	mesh.mesh.radius = radius
	mesh.mesh.height = radius * 2
	return mesh


func _material(color: Color, glowing := false) -> StandardMaterial3D:
	var key := [color, glowing]
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		if color.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if glowing:
			m.emission_enabled = true
			m.emission = color
		_materials[key] = m
	return _materials[key]
