# Headless check of furniture.gd: every T R C in map.txt is built, routes go around them, and a table stops you.
#   godot --headless --path mausebunker --script tests/furniture_test.gd
extends SceneTree

var main: Node
var frames := 0
var start: Vector3

func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "WRONG", " ", what)

func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func _process(_delta: float) -> bool:
	frames += 1
	var f = main.furniture
	if frames == 3:
		var letters := 0
		for r in main.rows:
			for ch in r:
				letters += int(ch in "TRC")
		check(f.pieces == letters and letters > 20, "every T R C is built: %d of %d" % [f.pieces, letters])
		check(f.get_children().filter(func(n): return n is MultiMeshInstance3D).size() == 4, "drawn as 4 MultiMeshes (steel, dark, cage, glass)")
		# a route along the row of lab tables (15..18, 1) may not step on them
		var path: Array = main.sound.route(Vector2i(15, 3), Vector2i(18, 3))
		check(not path.is_empty() and path.all(func(c): return not main.cell_at(c.x, c.y) in "TRC"), "routes go around furniture")
		check(main.sound.line_clear(main.centre(15, 2, 1), main.centre(15, 0.6, 1)), "sound still passes over a table")
		# stand south of the bench and walk north into it
		var p = main.player
		p.position = main.centre(16, 3, 1.0)
		p.yaw = 0.0          # look north
		start = p.position
		Input.action_press("move_forward")
	if frames == 150:
		Input.action_release("move_forward")
		var p = main.player
		check(p.position.z > main.centre(16, 1, 0).z + 0.3, "a table stops you (z %.2f, table front ≈ %.2f)" % [p.position.z, main.CELL * 1 + 0.77])
		check(start.z - p.position.z > 0.5, "but you did walk up to it (%.1f m)" % (start.z - p.position.z))
		print("all done")
		return true
	return false
