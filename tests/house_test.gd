extends SceneTree
# The house from docs/floorplan.jpg: furniture, windows and people block you; doors open; chairs rest.
func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for c in [["bureau", Vector2(8.5, 5.5)], ["dining table", Vector2(8.5, 8.5)], ["chair", Vector2(7.5, 8.5)], ["window", Vector2(14.5, 4.5)], ["person", Vector2(13.5, 10.5)], ["kitchen wall", Vector2(5.5, 8.5)], ["outside the house", Vector2(3.5, 1.5)], ["bed", Vector2(26.5, 10.5)]]:
		print("%s blocks: %s" % [c[0], "ok" if not main._can_occupy(c[1]) else "WRONG"])
	for c in [["entry", Vector2(21.5, 5.5)], ["carpet", Vector2(13.5, 7.5)], ["court", Vector2(20.5, 1.5)], ["kitchen", Vector2(2.5, 9.5)], ["hallway", Vector2(25.5, 5.5)], ["bedroom", Vector2(23.5, 9.5)]]:
		print("%s walkable: %s" % [c[0], "ok" if main._can_occupy(c[1]) else "WRONG"])
	# Entry -> living: face the door at (20,5) from (21.5,5.5), open it.
	main.player = Vector2(21.5, 5.5); main.facing = 3
	main._interact()
	print("door to living opens: %s" % ("ok" if main._can_occupy(Vector2(20.5, 5.5)) else "WRONG"))
	# Start position faces east: the door to the hallway is right there.
	var start = load("res://main.tscn").instantiate()
	var ahead: Vector2i = Vector2i(start.player) + start.DIRECTIONS[start.facing] * 2
	print("facing from the start: %s at %s %s" % [main.world[ahead.y][ahead.x], ahead, "ok" if main.world[ahead.y][ahead.x] == "|" else "WRONG"])
	start.free()
	main.player = Vector2(22.5, 5.5); main.facing = 1
	main._interact()
	print("door to hallway opens: %s" % ("ok" if main._can_occupy(Vector2(23.5, 5.5)) else "WRONG"))
	main.player = Vector2(28.5, 5.5); main.facing = 2
	main._interact()
	print("door to bedroom opens: %s" % ("ok" if main._can_occupy(Vector2(28.5, 6.5)) else "WRONG"))
	main.energy = 1
	main.player = Vector2(6.5, 8.5); main.facing = 1   # facing a dining chair
	main._interact()
	print("chair gives +1 energy: %d %s" % [main.energy, "ok" if main.energy == 2 else "WRONG"])
	main.player = Vector2(25.5, 10.5); main.facing = 1   # facing the bed
	main._interact()
	print("bed restores energy: %d %s" % [main.energy, "ok" if main.energy == 5 else "WRONG"])
	main.player = Vector2(13.5, 1.5); main.facing = 1   # butt at (14,1) in the court
	main._interact()
	print("butt picked up, court stays court: %s" % ("ok" if main.world[1][14] == ":" else "WRONG " + main.world[1][14]))
	quit()
