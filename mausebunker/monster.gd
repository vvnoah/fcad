# monster.gd — something lives in the bunker. It wanders, it listens, and when it sees you it hunts.
#
#   WANDER       walks slowly to random spots in the building
#   LISTEN       heard you (crank or footsteps within crank.gd's noise_radius): goes to where the sound was
#   HUNT         sees you: comes straight for you, faster than you can crank, a bit slower than you walk
#   caught       close enough: main.gd shows "Je bent gepakt" and starts again
#
# It sees you further when your light is on (a light in the dark is easy to spot).
# You can hear it too (all sounds made in code, in 3D: direction and distance, muffled further away):
#   footsteps   one heavy thud per metre walked: slow while wandering, fast when it hunts
#   breathing   a hoarse loop, faster and higher when it is after you
#   screech     once, the moment it starts hunting you
# Finding the way: map.txt is a grid, so a breadth-first search over the walkable cells gives the
# shortest route through the corridors; the monster then walks from cell centre to cell centre.
extends CharacterBody3D

enum { WANDER, LISTEN, HUNT }
const SPEED := { WANDER: 1.4, LISTEN: 2.6, HUNT: 3.6 }   # metres per second (you walk 4.0)
const SEE_LIT := 16.0          # metres: sees you this far with your light on
const SEE_DARK := 5.0          # ... and this far in the dark
const FORGET := 4.0            # seconds out of sight before it stops hunting
const REACH := 1.1             # metres: this close and you're caught

var main: Node                 # set by main.gd: the map (rows, cell_at, centre) and the player
var state := WANDER
var path: Array[Vector2i] = [] # cells still to walk, nearest first
var unseen := 0.0              # seconds since it last saw you
var _again := 0.0              # countdown to the next route update while hunting
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

const STEP := 1.0              # metres per footstep
const BREATH := { WANDER: 0.75, LISTEN: 1.0, HUNT: 1.6 }   # breathing speed (and pitch) per state
var steps := 0                 # footsteps so far (the tests count them)
var screeches := 0             # times it screeched
var _walked := 0.0             # metres since the last footstep
var _was := WANDER             # state last frame: to notice "just started hunting"
var _step := AudioStreamPlayer3D.new()
var _breath := AudioStreamPlayer3D.new()
var _screech := AudioStreamPlayer3D.new()


func _ready() -> void:
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = 0.35
	shape.shape.height = 2.2
	add_child(shape)
	collision_layer = 2           # its own layer: walls stop it, it doesn't push the player around
	collision_mask = 1
	_body()
	_sounds()


func _physics_process(delta: float) -> void:
	var player: CharacterBody3D = main.player
	var crank = main.crank
	var to_player := player.global_position - global_position
	var dist := to_player.length()

	if dist < REACH:
		main.caught()
		return

	# Senses: sight first, then hearing.
	if _sees(player, dist, crank.light_on()):
		unseen = 0.0
		_again -= delta
		if state != HUNT or _again <= 0.0:   # while hunting, re-plan twice a second
			state = HUNT
			_go_to(player.global_position)
			_again = 0.5
	else:
		unseen += delta
		if state == HUNT and unseen > FORGET:
			state = LISTEN                 # lost you: go check the last place it saw you
		if dist < crank.noise_radius():
			state = LISTEN if state != HUNT else HUNT
			_go_to(player.global_position)
	if path.is_empty():
		state = WANDER
		_go_to(_random_spot())
		if path.is_empty():           # that spot was closed off (or right here): try another next frame
			return

	# Walk to the next cell centre on the route.
	var next: Vector3 = main.centre(path[0].x, path[0].y, global_position.y)
	var flat := Vector3(next.x - global_position.x, 0, next.z - global_position.z)
	if flat.length() < 0.3:
		path.pop_front()
	else:
		var v: Vector3 = flat.normalized() * SPEED[state]
		velocity.x = v.x
		velocity.z = v.z
		look_at(global_position + flat, Vector3.UP)
	velocity.y = 0.0 if is_on_floor() else velocity.y - gravity * delta
	var before := global_position
	move_and_slide()
	_hear(Vector2(global_position.x - before.x, global_position.z - before.z).length())


func _sees(player: Node3D, dist: float, lit: bool) -> bool:
	if dist > (SEE_LIT if lit else SEE_DARK):
		return false
	# A ray from its eyes to your eyes: does a wall come in between?
	var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.8, 0), player.global_position + Vector3(0, 0.7, 0))
	ray.exclude = [get_rid(), player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


# --- finding the way on the map grid ------------------------------------------------------------

func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / main.CELL)), int(floor(p.z / main.CELL)))


func walkable(c: Vector2i) -> bool:
	return main.cell_at(c.x, c.y) != "#"


func _go_to(target: Vector3) -> void:
	path = route(cell_of(global_position), cell_of(target))


## Shortest list of cells from `from` to `to` (without `from`), or [] if there is no way.
func route(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var came := {from: from}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c == to:
			break
		for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + step
			if not came.has(n) and walkable(n):
				came[n] = c
				queue.push_back(n)
	var out: Array[Vector2i] = []
	if not came.has(to):
		return out
	var c := to
	while c != from:
		out.push_front(c)
		c = came[c]
	return out


func _random_spot() -> Vector3:
	for _try in 50:
		var y: int = randi() % main.rows.size()
		var x: int = randi() % main.rows[y].length()
		if walkable(Vector2i(x, y)):
			return main.centre(x, y, 0.0)
	return global_position


# --- what it looks like: tall, thin, dark, two dim eyes ----------------------------------------
func _body() -> void:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.05, 0.05, 0.06)
	skin.roughness = 0.9
	var body := MeshInstance3D.new()
	body.mesh = CapsuleMesh.new()
	body.mesh.radius = 0.32
	body.mesh.height = 2.2
	body.material_override = skin
	add_child(body)
	var glow := StandardMaterial3D.new()
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.15, 0.1)
	glow.emission_energy_multiplier = 3.0
	for side in [-0.09, 0.09]:
		var eye := MeshInstance3D.new()
		eye.mesh = SphereMesh.new()
		eye.mesh.radius = 0.035
		eye.mesh.height = 0.07
		eye.material_override = glow
		eye.position = Vector3(side, 0.8, -0.3)   # front = -z, the way look_at() faces
		add_child(eye)


# --- what it sounds like ---------------------------------------------------------------------
# AudioStreamPlayer3D: Godot places the sound where the monster is and plays it from the camera's
# point of view, so left/right and near/far come for free. attenuation_filter: further = more muffled.
func _sounds() -> void:
	for p in [[_step, _thud(), 6.0], [_breath, _breathing(), 0.0], [_screech, _shriek(), 10.0]]:
		var player: AudioStreamPlayer3D = p[0]
		player.stream = p[1]
		player.volume_db = p[2]
		player.unit_size = 4.0                     # full loudness within ~4 m, then it fades
		player.max_distance = 30.0                 # beyond 30 m: silent
		player.attenuation_filter_cutoff_hz = 1500.0
		player.attenuation_filter_db = -18.0       # far away = muffled, as through concrete
		player.position = Vector3(0, 0.6, 0)       # about where its chest is
		add_child(player)
	_breath.play()


## Called every physics frame with how far it just walked (metres).
func _hear(moved: float) -> void:
	_walked += moved
	if _walked >= STEP:
		_walked = 0.0
		steps += 1
		_step.pitch_scale = randf_range(0.85, 1.1)   # no two steps alike
		_step.volume_db = 9.0 if state == HUNT else 4.0
		_step.play()
	_breath.pitch_scale = BREATH[state]
	if state == HUNT and _was != HUNT:
		screeches += 1
		_screech.play()
	_was = state


## Build a short 8-bit sound from a function of time t (seconds) that returns -1..1.
func _make(seconds: float, wave: Callable, loop := false) -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	data.resize(int(rate * seconds))
	for i in data.size():
		data[i] = int(clamp(wave.call(float(i) / rate), -1.0, 1.0) * 110.0) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = rate
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = data.size()
	return wav


## A heavy footstep: a low thump (55 Hz, dying fast) with a little grit on top.
func _thud() -> AudioStreamWAV:
	var wave := func(t: float) -> float:
		return (sin(TAU * 55.0 * t) + 0.3 * randf_range(-1, 1)) * exp(-t * 18.0)
	return _make(0.25, wave)


## Hoarse breathing, 3 s: in (quieter, shorter), out (louder, longer). The noise is smoothed
## (each sample moves only part of the way to a new random value) so it sounds like air, not hiss.
func _breathing() -> AudioStreamWAV:
	var air := [0.0]                 # in an array, so the function below can change it
	var wave := func(t: float) -> float:
		air[0] += 0.18 * (randf_range(-1, 1) - air[0])
		var breath := 0.0
		if t < 1.2:
			breath = 0.5 * pow(sin(PI * t / 1.2), 2)          # in
		elif t > 1.4:
			breath = pow(sin(PI * (t - 1.4) / 1.6), 2)        # out
		return air[0] * 3.0 * breath * (0.8 + 0.2 * sin(TAU * 70.0 * t))
	return _make(3.0, wave, true)


## The screech when it sees you: a tone sliding down (900 → 300 Hz), rough, fading out.
func _shriek() -> AudioStreamWAV:
	var wave := func(t: float) -> float:
		var f := 900.0 - 750.0 * t
		return (sin(TAU * f * t) * 0.7 + randf_range(-1, 1) * 0.4) * min(t * 20.0, 1.0) * exp(-t * 2.5)
	return _make(0.8, wave)
