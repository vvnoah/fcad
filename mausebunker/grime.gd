# grime.gd — makes the bunker look used and abandoned: concrete with a texture, water streaks down the walls,
# stains on the floor, and enamel signs with room numbers next to the doorways.
#
# Everything is made in code (like the birdsong and the crank's sounds): no image files.
# A fixed SEED puts every streak and stain in the same place on every visit, like the flowers in peace.
# In peaceful mode the bunker stays clean: concrete and signs, but no streaks or stains.
#
# Phone-friendly: all streaks share one texture and all stains share another, and they're flat planes
# just in front of the wall or floor (that works in the "compatibility" renderer that the web build uses).
# Later, with Godot 4.8: these planes can become real Decal nodes, which wrap around corners.
extends Node3D

const SEED := 1975         # the year the Mäusebunker was finished, roughly
const STREAKS := 0.22      # chance that a piece of wall facing a room gets a water streak
const STAINS := 0.05       # chance that a floor cell gets a stain
const LIFT := 0.012        # metres between a plane and its wall/floor: just enough so they don't flicker into each other
# Words on some signs (German, the building is in Berlin). Most signs only have a room number.
const WORDS := ["LABOR", "TIERHALTUNG", "KEIN ZUTRITT", "SCHLEUSE", "LAGER", "SPÜLRAUM"]

var main: Node             # main.gd: the map (rows, cell_at, centre, CELL, HEIGHT) and peaceful
var rng := RandomNumberGenerator.new()
var streaks: Array[MeshInstance3D] = []   # kept so the test can count them
var stains: Array[MeshInstance3D] = []
var signs: Array[Node3D] = []


func _ready() -> void:
	rng.seed = SEED
	_concrete()
	if not main.peaceful:
		_add_streaks()
		_add_stains()
	_add_signs()


# --- 1. Concrete: a noise pattern on every wall, floor and ceiling --------------------------------
func _concrete() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = SEED
	noise.frequency = 0.03                       # bigger blotches…
	noise.fractal_octaves = 5                    # …with finer grain on top
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.seamless = true                          # no visible seams where the texture repeats
	tex.width = 256
	tex.height = 256
	var ramp := Gradient.new()                   # noise (0…1) → dark grey … light grey
	ramp.set_color(0, Color(0.55, 0.55, 0.53))
	ramp.set_color(1, Color(1.15, 1.13, 1.1))    # a bit over 1: lighter than the base grey
	tex.color_ramp = ramp
	var c: StandardMaterial3D = main.concrete    # the one material every box already uses
	if not main.peaceful:                        # peace: whitewashed walls are smooth; only the floor keeps grain
		c.albedo_texture = tex
	# Triplanar = project the texture from the side, the top and the front, in world space:
	# long walls and short walls get the same grain, nothing stretched, without any UV work.
	c.uv1_triplanar = true
	c.uv1_world_triplanar = true
	c.uv1_scale = Vector3(0.35, 0.35, 0.35)      # one repeat ≈ 3 m
	var f: StandardMaterial3D = main.floor_material   # peace: its own terracotta floor, same grain
	if f != c:
		var calm := tex.duplicate() as NoiseTexture2D  # the same grain, much softer: worn tiles, not marble
		var soft := Gradient.new()
		soft.set_color(0, Color(0.88, 0.88, 0.88))
		soft.set_color(1, Color(1.06, 1.06, 1.06))
		calm.color_ramp = soft
		f.albedo_texture = calm
		f.uv1_triplanar = true
		f.uv1_world_triplanar = true
		f.uv1_scale = c.uv1_scale


# --- 2. Water streaks: dark drips running down from the ceiling ----------------------------------
func _add_streaks() -> void:
	var paint := _stain_material(_streak_image())
	# Every wall cell, each of its four sides: if a room (inside floor) is on that side, maybe a streak.
	for y in main.rows.size():
		for x in main.rows[y].length():
			if main.cell_at(x, y) != "#":
				continue
			for side in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var next: String = main.cell_at(x + side.x, y + side.y)
				if next == "#" or next in main.OUTSIDE or rng.randf() > STREAKS:
					continue
				var quad := QuadMesh.new()
				var long := rng.randf_range(1.0, 2.6)                  # how far down it runs
				quad.size = Vector2(rng.randf_range(0.5, 1.3), long)
				var streak := _plane(quad, paint)
				# on the wall's face, hanging from the ceiling, slid a bit sideways so they don't line up
				var face: Vector3 = main.centre(x, y, main.HEIGHT - long / 2) + Vector3(side.x, 0, side.y) * (main.CELL / 2 + LIFT)
				var along := Vector3(side.y, 0, side.x) * rng.randf_range(-0.3, 0.3)
				streak.position = face + along
				streak.look_at(streak.position + Vector3(side.x, 0, side.y))   # the plane's front faces the room…
				streak.rotate_object_local(Vector3.UP, PI)                     # …(a quad faces +z, look_at aims -z)
				streaks.append(streak)


# A 64×128 picture of drips: each column gets its own length and darkness, fading towards the bottom.
func _streak_image() -> Image:
	var img := Image.create(64, 128, false, Image.FORMAT_RGBA8)
	var length := 0.6
	var dark := 0.75
	for x in 64:
		# neighbouring columns look alike (a drip is a few pixels wide), with now and then a jump
		length = clamp(length + rng.randf_range(-0.08, 0.08), 0.2, 1.0)
		dark = clamp(dark + rng.randf_range(-0.12, 0.12), 0.45, 1.0)
		var edge: float = min(x, 63 - x) / 12.0                # fade out at the left and right edge
		for y in 128:
			var down := y / 128.0                              # 0 = top (ceiling), 1 = bottom
			var a: float = clamp(1.0 - down / length, 0.0, 1.0) * dark * min(edge, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return img


# --- 3. Stains on the floor: dark blotches with a ragged edge ------------------------------------
func _add_stains() -> void:
	var paint := _stain_material(_stain_image())
	for y in main.rows.size():
		for x in main.rows[y].length():
			var here: String = main.cell_at(x, y)
			if here == "#" or here in main.OUTSIDE or rng.randf() > STAINS:
				continue
			var quad := QuadMesh.new()
			quad.orientation = PlaneMesh.FACE_Y                   # lying flat, facing up
			var wide := rng.randf_range(0.8, 2.2)
			quad.size = Vector2(wide, wide * rng.randf_range(0.6, 1.0))
			var stain := _plane(quad, paint)
			stain.position = main.centre(x, y, LIFT) + Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))
			stain.rotation.y = rng.randf() * TAU
			stains.append(stain)


# A 128×128 round blotch: dark in the middle, a ragged edge from noise.
func _stain_image() -> Image:
	var noise := FastNoiseLite.new()
	noise.seed = SEED + 1
	noise.frequency = 0.06
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var r := Vector2(x - 64, y - 64).length() / 64.0       # 0 = middle, 1 = edge
			var ragged := r + noise.get_noise_2d(x, y) * 0.35       # push the edge in and out
			var a: float = clamp((1.0 - ragged) * 2.0, 0.0, 1.0) * 0.85
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return img


# The same dark-brown paint for streaks and stains; the picture only says where it is thick or thin (alpha).
func _stain_material(img: Image) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.albedo_color = Color(0.09, 0.07, 0.04)       # rust and old water: darker than any concrete
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	return m


func _plane(quad: QuadMesh, paint: Material) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	p.mesh = quad
	p.material_override = paint
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # paint doesn't cast shadows
	add_child(p)
	return p


# --- 4. Signs: an enamel plate with a room number next to every doorway --------------------------
# A doorway = a floor cell with a wall on both sides (left+right, or above+below) and floor in front and behind.
func _add_signs() -> void:
	var number := 1
	for y in main.rows.size():
		for x in main.rows[y].length():
			if main.cell_at(x, y) in "#" + main.OUTSIDE:
				continue
			var wall := Vector2i.ZERO        # which neighbour is the wall the sign hangs on
			if _wall(x - 1, y) and _wall(x + 1, y) and _open(x, y - 1) and _open(x, y + 1):
				wall = Vector2i(1, 0)        # door in an east-west wall: sign on the wall to the east
			elif _wall(x, y - 1) and _wall(x, y + 1) and _open(x - 1, y) and _open(x + 1, y):
				wall = Vector2i(0, 1)        # door in a north-south wall: sign on the wall to the south
			else:
				continue
			# "1.07": floor 1, room 7. Every third room also says what it was.
			var text := "1.%02d" % number
			if number % 3 == 0:
				text += "\n" + WORDS[rng.randi() % WORDS.size()]
			number += 1
			# the plate goes on both faces of that wall piece, so you see it from both sides of the door
			var front := Vector2i(wall.y, wall.x)          # the direction you look through the door
			for facing in [front, -front]:
				_sign(Vector2i(x, y) + wall, facing, text)


func _wall(x: int, y: int) -> bool:
	return main.cell_at(x, y) == "#"


func _open(x: int, y: int) -> bool:
	return not _wall(x, y)


func _sign(cell: Vector2i, facing: Vector2i, text: String) -> void:
	var plaque := Node3D.new()
	add_child(plaque)
	var dir := Vector3(facing.x, 0, facing.y)
	plaque.position = main.centre(cell.x, cell.y, 1.9) + dir * (main.CELL / 2 + 0.02)
	plaque.look_at(plaque.position + dir)
	plaque.rotate_object_local(Vector3.UP, PI)            # front (+z) towards you
	var plate := MeshInstance3D.new()
	plate.mesh = QuadMesh.new()
	# as wide as the longest line (≈ 6 cm a letter at this size), at least 0.4 m
	var longest := 0
	for line in text.split("\n"):
		longest = max(longest, line.length())
	plate.mesh.size = Vector2(max(0.4, longest * 0.06 + 0.12), 0.22 if not "\n" in text else 0.34)
	var enamel := StandardMaterial3D.new()
	enamel.albedo_color = Color(0.82, 0.84, 0.8)        # off-white enamel, gone a bit grey
	enamel.roughness = 0.4                              # a little shine when your light hits it
	plate.material_override = enamel
	plaque.add_child(plate)
	var label := Label3D.new()
	label.text = text
	label.font_size = 48
	label.pixel_size = 0.0022                           # → letters about 7 cm high
	label.modulate = Color(0.12, 0.2, 0.35)             # dark blue paint
	label.outline_size = 0
	label.shaded = true                                 # lit like the wall: unreadable in the dark, until your light finds it
	label.position.z = 0.003
	plaque.add_child(label)
	signs.append(plaque)
