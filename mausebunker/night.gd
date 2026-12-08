# night.gd — the peaceful night: lovely instead of just dark (peaceful mode only).
#
#   Night-lights   at night the ceiling lamps turn warm amber and softer: pools of warm light in a blue bunker
#   Stars + moon   ~350 small points and a pale moon with a halo, high above the courtyard, fading in at dusk
#   Fireflies      60 glowing dots drifting over the garden, each blinking in its own rhythm
#   Night-lights   small amber lights low on the walls, every few metres: a warm trail through the dark rooms
#                  (only glowing shapes, no real light: almost free on a phone)
# (The crickets that sing when the birds sleep are in birds.gd; the moonlight colours in daynight.gd.)
#
# Phone-friendly like the furniture: all stars are one MultiMesh, all fireflies another (+ one for their glow),
# so three draws in all. A fixed seed puts every star and firefly in the same place on every visit.
extends Node3D

const SEED := 1999
const STARS := 350
const FIREFLIES := 60
const DARK_BELOW := 0.35       # daylight under this: stars and fireflies show, fully at 0
const NIGHT_LAMP := Color(1.0, 0.68, 0.38)   # amber night-light
const NIGHT_ENERGY := 0.9

var main: Node                 # set by main.gd: rows, centre(), daynight, peace_lamps
var darkness := 0.0            # 0 by day … 1 at night (tests read it)
var _stars := MultiMeshInstance3D.new()
var _flies := MultiMesh.new()
var _glows := MultiMesh.new()
var _fly_paths: Array = []     # per firefly: [home position, speed, phase, blink speed]
var _star_paint := StandardMaterial3D.new()
var _fading: Array = []        # [material, its alpha at full night]: everything that fades in at dusk
var _night_things: Array[Node3D] = []   # hidden by day
var _time := 0.0
var _lamps_at_night := false


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	_add_stars(rng)
	_add_moon()
	_add_fireflies(rng)
	_add_wall_lights()


func _process(delta: float) -> void:
	_time += delta
	darkness = clamp(1.0 - main.daynight.daylight / DARK_BELOW, 0.0, 1.0)
	for thing in _night_things:
		thing.visible = darkness > 0.0
	for fade in _fading:
		fade[0].albedo_color.a = fade[1] * darkness
	_move_fireflies()
	var night: bool = main.daynight.daylight < main.NIGHT_BELOW
	if night != _lamps_at_night:
		_lamps_at_night = night
		_switch_lamps(night)


# --- night-lights ---------------------------------------------------------------------------------
## Each peaceful lamp is [OmniLight3D, its tube's glow material, day colour, day energy] (main.gd keeps the list).
func _switch_lamps(night: bool) -> void:
	for lamp in main.peace_lamps:
		var light: OmniLight3D = lamp[0]
		light.light_color = NIGHT_LAMP if night else lamp[2]
		light.light_energy = NIGHT_ENERGY if night else lamp[3]
		lamp[1].emission = light.light_color


# --- stars ----------------------------------------------------------------------------------------
func _add_stars(rng: RandomNumberGenerator) -> void:
	var sky_centre := _courtyard_middle() + Vector3(0, 0, 0)
	var dot := SphereMesh.new()
	dot.radius = 0.25
	dot.height = 0.5
	dot.radial_segments = 6                    # a star is a few pixels: no need for a round ball
	dot.rings = 3
	_star_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_star_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_star_paint.disable_fog = true             # the haze would swallow them
	_star_paint.albedo_color = Color(1.0, 0.97, 0.9, 0.0)
	dot.material = _star_paint
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = dot
	many.instance_count = STARS
	for i in STARS:
		# A random direction on the upper half of the sky, at least 35° up (you see them through the courtyard)
		var up := rng.randf_range(deg_to_rad(35), deg_to_rad(90))
		var around := rng.randf_range(0, TAU)
		var direction := Vector3(cos(up) * cos(around), sin(up), cos(up) * sin(around))
		var size := 0.6 + pow(rng.randf(), 4) * 1.6   # most stars small, a few bright ones
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), sky_centre + direction * 150.0))
	_stars.multimesh = many
	_fading.append([_star_paint, 1.0])
	_night_things.append(_stars)
	add_child(_stars)


# --- the moon: a pale disc with a soft halo, in the north (ahead when you walk into the courtyard) ---------------------------------
func _add_moon() -> void:
	var at := _courtyard_middle() + Vector3(0.25, 0.7, -0.75).normalized() * 160.0
	for layer in [[5.0, Color(1.0, 0.97, 0.86), 1.0], [11.0, Color(0.75, 0.82, 1.0), 0.12]]:   # disc, then halo
		var ball := SphereMesh.new()
		ball.radius = layer[0]
		ball.height = layer[0] * 2
		var paint := _glow_paint(layer[1])
		ball.material = paint
		var drawn := MeshInstance3D.new()
		drawn.mesh = ball
		drawn.position = at
		add_child(drawn)
		_fading.append([paint, layer[2]])
		_night_things.append(drawn)


## Something that glows on its own: unlit, see-through, not swallowed by the haze.
func _glow_paint(colour: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.disable_fog = true
	paint.albedo_color = Color(colour, 0.0)
	return paint


# --- night-lights low on the walls ----------------------------------------------------------------
## Every third floor cell indoors that has a wall beside it gets a small amber light on that wall, 30 cm up.
func _add_wall_lights() -> void:
	var plugs: Array[Transform3D] = []
	var halos: Array[Transform3D] = []
	for y in main.rows.size():
		for x in main.rows[y].length():
			var here: String = main.rows[y][x]
			if here == "#" or here in main.OUTSIDE or (x + y) % 3 != 0:
				continue
			for side in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
				if main.cell_at(x + side.x, y + side.y) != "#":
					continue
				var toward := Vector3(side.x, 0, side.y)
				var at: Vector3 = main.centre(x, y, 0.3) + toward * (main.CELL / 2 - 0.02)
				var flat := Vector3(0.16, 0.07, 0.03) if side.x == 0 else Vector3(0.03, 0.07, 0.16)
				plugs.append(Transform3D(Basis.from_scale(flat), at))
				halos.append(Transform3D(Basis(), at - toward * 0.05))
				break                          # one light per cell is enough
	_add_glowing(BoxMesh.new(), plugs, Color(1.0, 0.72, 0.4), 1.0)
	var halo := SphereMesh.new()
	halo.radius = 0.22
	halo.height = 0.44
	halo.radial_segments = 8
	halo.rings = 4
	_add_glowing(halo, halos, Color(1.0, 0.6, 0.3), 0.18)


func _add_glowing(mesh: PrimitiveMesh, places: Array[Transform3D], colour: Color, alpha: float) -> void:
	var paint := _glow_paint(colour)
	mesh.material = paint
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
	var drawn := MultiMeshInstance3D.new()
	drawn.multimesh = many
	add_child(drawn)
	_fading.append([paint, alpha])
	_night_things.append(drawn)


# --- fireflies ------------------------------------------------------------------------------------
func _add_fireflies(rng: RandomNumberGenerator) -> void:
	var grass := []                            # every outside cell: where the fireflies live
	for y in main.rows.size():
		for x in main.rows[y].length():
			if main.rows[y][x] in main.OUTSIDE:
				grass.append(Vector2i(x, y))
	if grass.is_empty():
		return
	for i in FIREFLIES:
		var cell: Vector2i = grass[rng.randi() % grass.size()]
		var home: Vector3 = main.centre(cell.x, cell.y, rng.randf_range(0.4, 1.8))
		_fly_paths.append([home, rng.randf_range(0.2, 0.5), rng.randf_range(0, TAU), rng.randf_range(0.6, 1.4)])
	_add_fly_layer(_flies, 0.05, 1.0)          # the bright little body
	_add_fly_layer(_glows, 0.28, 0.3)          # a soft glow around it


func _add_fly_layer(many: MultiMesh, radius: float, strength: float) -> void:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2
	ball.radial_segments = 8
	ball.rings = 4
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true    # each firefly's own brightness (its blink) comes in as a colour
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.disable_fog = true
	paint.albedo_color = Color(1, 1, 1, strength)
	ball.material = paint
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = ball
	many.instance_count = _fly_paths.size()
	var drawn := MultiMeshInstance3D.new()
	drawn.multimesh = many
	add_child(drawn)


## Each firefly wanders in a slow loop around its home, and blinks: mostly dark, then a soft glow.
func _move_fireflies() -> void:
	for i in _fly_paths.size():
		var path: Array = _fly_paths[i]
		var t: float = _time * path[1] + path[2]
		var at: Vector3 = path[0] + Vector3(sin(t) * 1.2, sin(t * 1.7) * 0.3, cos(t * 0.8) * 1.2)
		var blink: float = pow(max(0.0, sin(_time * path[3] + path[2] * 3.0)), 1.5) * darkness   # on about half the time
		var glow := Color(0.78, 1.0, 0.35, blink)  # yellow-green, like the real ones
		var place := Transform3D(Basis(), at)
		_flies.set_instance_transform(i, place)
		_flies.set_instance_color(i, glow)
		_glows.set_instance_transform(i, place)
		_glows.set_instance_color(i, glow)


func _courtyard_middle() -> Vector3:
	var total := Vector3.ZERO
	var count := 0
	for y in main.rows.size():
		for x in main.rows[y].length():
			if main.rows[y][x] in main.OUTSIDE:
				total += main.centre(x, y, 0.0)
				count += 1
	return total / max(1, count)
