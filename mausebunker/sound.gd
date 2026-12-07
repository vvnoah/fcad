# sound.gd — how sound travels through the bunker. The cheap version of "raytraced audio".
#
# Real raytraced audio shoots thousands of rays through the room. We don't need that: the building is
# a grid (map.txt), so we can ask the grid two questions instead:
#
#   1. Is there a straight, open line between the two?  (line_clear: walk along the line, cell by cell)
#        yes → the sound comes straight at you
#        no  → it is blocked by concrete: it reaches you around the corners, along the corridors
#   2. How long is that way around?  (route: breadth-first search over the walkable cells)
#        that length decides how loud it is, and the last corner you can see is where it seems to come from
#
# The same answer works both ways: you hear the monster, and the monster hears you, through the
# corridors and never through a wall. That is the "fair hearing".
#
# Echo: inside, sounds go to the "Echo" bus (a reverb: concrete!); in the open courtyard (",") they don't.
extends Node

const ECHO := "Echo"
var main: Node                 # set by main.gd: rows, cell_at, centre, CELL


func _ready() -> void:
	# Make the Echo bus once (a reload of the scene must not make a second one).
	if AudioServer.get_bus_index(ECHO) == -1:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, ECHO)
		AudioServer.set_bus_send(i, "Master")
		var reverb := AudioEffectReverb.new()
		reverb.room_size = 0.75      # a long concrete corridor
		reverb.damping = 0.3         # concrete hardly swallows anything
		reverb.wet = 0.35
		reverb.dry = 1.0
		AudioServer.add_bus_effect(i, reverb)


func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / main.CELL)), int(floor(p.z / main.CELL)))


## Can you walk here? Not into walls, and not into furniture (T R C, furniture.gd): routes go around both.
func walkable(c: Vector2i) -> bool:
	var here: String = main.cell_at(c.x, c.y)
	return here != "#" and not here in "TRC"


## Does sound pass straight through here? Only walls stop it; it goes over a table.
func open_air(c: Vector2i) -> bool:
	return main.cell_at(c.x, c.y) != "#"


## Which bus a sound at this spot plays on: echo indoors, dry in the courtyard.
func bus_at(p: Vector3) -> String:
	var c := cell_of(p)
	return "Master" if main.cell_at(c.x, c.y) == "," else ECHO


## Is the straight line from a to b free of walls? Checks a point every quarter cell.
func line_clear(a: Vector3, b: Vector3) -> bool:
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	var n := int(ceil(flat.length() / (main.CELL * 0.25)))
	for i in n + 1:
		if not open_air(cell_of(a + flat * (float(i) / max(n, 1)))):
			return false
	return true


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


## How a sound made at `source` reaches someone at `ear`:
##   metres  how far it travels (straight, or the way around through the corridors; INF = no way at all)
##   direct  true = open line, false = around corners (so: muffled)
##   from    where it seems to come from: the source itself, or the last corner the ear can see
func travel(source: Vector3, ear: Vector3) -> Dictionary:
	if line_clear(source, ear):
		return { metres = Vector2(source.x - ear.x, source.z - ear.z).length(), direct = true, from = source }
	var path := route(cell_of(ear), cell_of(source))    # walk from the ear towards the sound
	if path.is_empty():
		return { metres = INF, direct = false, from = source }
	var corner: Vector3 = main.centre(path[0].x, path[0].y, source.y)
	for c in path:                                      # the furthest cell along the way the ear still sees
		var p: Vector3 = main.centre(c.x, c.y, source.y)
		if not line_clear(ear, p):
			break
		corner = p
	return { metres = path.size() * main.CELL, direct = false, from = corner }
