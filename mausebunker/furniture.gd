# furniture.gd — what the lab left behind: steel lab tables, racks of animal cages, lockers.
# Placed with letters in map.txt, like everything else:
#
#   T  lab table (steel, waist high; some bottles left on it)
#   R  rack with plastic animal cages (tall: the monster can't see through it, so it's a place to hide)
#   C  steel locker
#
# Each piece stands with its back against a wall next to it (it looks for one: north, south, west, east).
# Several T or R next to each other become one long bench or wall of racks, because each fills its cell's width.
#
# Furniture blocks walking (yours and the monster's route, sound.gd walkable), but not sound: noise goes over a table.
#
# Fast on a phone: every steel part in the building is ONE box mesh, stretched and placed many times
# by a MultiMesh (one draw for all of it). The same for all cages, and for all bottles.
extends Node3D

const LETTERS := "TRC"
const SEED := 1975

var main: Node                          # main.gd: rows, cell_at, centre, CELL
var rng := RandomNumberGenerator.new()
var pieces := 0                         # how many were built (for the test)
var _parts := {"steel": [], "dark": [], "cage": [], "glass": []}   # kind → list of Transform3D


func _ready() -> void:
	rng.seed = SEED
	for y in main.rows.size():
		for x in main.rows[y].length():
			var ch: String = main.cell_at(x, y)
			if ch in LETTERS:
				_piece(ch, x, y)
	_draw_all()


# One piece of furniture: find the wall behind it, build it facing away from that wall, make it solid.
func _piece(ch: String, x: int, y: int) -> void:
	var back := Vector2i(0, 1)          # no wall around: just face north
	for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		if main.cell_at(x + d.x, y + d.y) == "#":
			back = d
			break
	# pivot: at the cell's centre on the floor, its -z pointing at the wall behind
	var pivot := Transform3D.IDENTITY.looking_at(Vector3(back.x, 0, back.y), Vector3.UP)
	pivot.origin = main.centre(x, y, 0.0)
	var size: Vector3
	match ch:
		"T": size = _table(pivot)
		"R": size = _rack(pivot)
		"C": size = _locker(pivot)
	# one invisible box to bump into, the size of the whole piece
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.transform = pivot * Transform3D(Basis.IDENTITY, Vector3(0, size.y / 2, _against_wall(size.z)))
	add_child(body)
	pieces += 1


# z (in the piece's own frame) of something `deep` metres deep, standing 2 cm from the wall behind it.
func _against_wall(deep: float) -> float:
	return -main.CELL / 2 + deep / 2 + 0.02


# Remember a box: `kind` (which material), its size, and where its centre is in the piece's frame.
func _box(pivot: Transform3D, kind: String, size: Vector3, at: Vector3) -> void:
	_parts[kind].append(pivot * Transform3D(Basis.from_scale(size), at))


# --- the three pieces (sizes in metres; x = width along the wall, y = up, z = depth from the wall) ---
func _table(p: Transform3D) -> Vector3:
	var w: float = main.CELL - 0.02           # full cell width: tables in a row become one bench
	var d := 0.75
	var z := _against_wall(d)
	_box(p, "steel", Vector3(w, 0.05, d), Vector3(0, 0.9, z))             # the top
	_box(p, "steel", Vector3(w - 0.1, 0.03, d - 0.1), Vector3(0, 0.2, z))  # a shelf underneath
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_box(p, "dark", Vector3(0.05, 0.9, 0.05), Vector3(sx * (w / 2 - 0.05), 0.45, z + sz * (d / 2 - 0.05)))
	# what was left on it: a few bottles, not on every table
	for i in rng.randi_range(0, 4):
		var tall := rng.randf_range(0.12, 0.28)
		_box(p, "glass", Vector3(0.07, tall, 0.07), Vector3(rng.randf_range(-w / 2 + 0.1, w / 2 - 0.1), 0.925 + tall / 2, z + rng.randf_range(-0.2, 0.25)))
	return Vector3(w, 0.95, d)


func _rack(p: Transform3D) -> Vector3:
	var w: float = main.CELL - 0.06
	var d := 0.5
	var tall := 1.9
	var z := _against_wall(d)
	for sx in [-1, 1]:                  # four uprights
		for sz in [-1, 1]:
			_box(p, "dark", Vector3(0.04, tall, 0.04), Vector3(sx * (w / 2 - 0.02), tall / 2, z + sz * (d / 2 - 0.02)))
	for level in 4:                     # four shelves of cages
		var h := 0.12 + level * 0.45
		_box(p, "steel", Vector3(w, 0.03, d), Vector3(0, h, z))
		for slot in 3:
			if rng.randf() < 0.2:
				continue                # an empty spot: someone took that cage
			var cx := (slot - 1) * (w / 3)
			_box(p, "cage", Vector3(w / 3 - 0.06, 0.26, d - 0.06), Vector3(cx, h + 0.145, z))
			_box(p, "dark", Vector3(w / 3 - 0.04, 0.02, d - 0.04), Vector3(cx, h + 0.285, z))   # its wire lid
	_box(p, "steel", Vector3(w, 0.03, d), Vector3(0, tall, z))   # the top
	return Vector3(w, tall, d)


func _locker(p: Transform3D) -> Vector3:
	var w := 0.9
	var d := 0.5
	var tall := 1.95
	var z := _against_wall(d)
	var x := rng.randf_range(-0.2, 0.2)      # not exactly in the middle of the cell
	_box(p, "steel", Vector3(w, tall, d), Vector3(x, tall / 2, z))
	_box(p, "dark", Vector3(0.01, tall - 0.1, 0.01), Vector3(x, tall / 2, z + d / 2 + 0.005))   # the gap between its two doors
	for i in 3:                              # air slits at the top of each door
		for side in [-1, 1]:
			_box(p, "dark", Vector3(0.25, 0.015, 0.01), Vector3(x + side * w / 4, tall - 0.2 - i * 0.04, z + d / 2 + 0.005))
	return Vector3(w + 0.4, tall, d)         # +0.4: the locker can sit anywhere in that width


# --- draw: one MultiMesh per material ----------------------------------------------------------
func _draw_all() -> void:
	var looks := {
		"steel": _paint(Color(0.55, 0.58, 0.56), 0.15, 0.55),    # old lab steel, a bit green-grey (little metal: there is nothing to reflect in the dark)
		"dark": _paint(Color(0.14, 0.14, 0.14), 0.2, 0.6),       # legs, uprights, lids
		"cage": _paint(Color(0.85, 0.78, 0.55, 0.55), 0.0, 0.3), # yellowed see-through plastic
		"glass": _paint(Color(0.55, 0.65, 0.6, 0.5), 0.0, 0.1),  # dusty bottles
	}
	for kind in _parts:
		var list: Array = _parts[kind]
		if list.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = BoxMesh.new()             # 1×1×1: each transform stretches it to the right size
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = looks[kind]
		add_child(mmi)


func _paint(c: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m
