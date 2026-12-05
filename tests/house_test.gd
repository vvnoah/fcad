extends SceneTree
# The house from docs/floorplan.jpg: furniture, windows and people block you; doors open.
func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for c in [["kitchen counter", Vector2(1.5, 7.5)], ["table", Vector2(9.5, 8.5)], ["window", Vector2(14.5, 4.5)], ["person", Vector2(16.5, 9.5)], ["bed", Vector2(27.5, 10.5)], ["outside the map", Vector2(3.5, 1.5)]]:
		print("%s blocks: %s" % [c[0], "ok" if not main._can_occupy(c[1]) else "WRONG"])
	for c in [["hall", Vector2(21.5, 10.5)], ["living rug", Vector2(14.5, 8.5)], ["koer", Vector2(20.5, 1.5)]]:
		print("%s walkable: %s" % [c[0], "ok" if main._can_occupy(c[1]) else "WRONG"])
	# Hall -> koer: face the door at (21,4) from (21.5,5.5), open it, walk through.
	main.player = Vector2(21.5, 5.5); main.facing = 0
	main._interact()
	print("koer door opens: %s" % ("ok" if main._can_occupy(Vector2(21.5, 4.5)) else "WRONG"))
	main.player = Vector2(9.5, 6.5); main.facing = 2   # facing the table
	main._interact()
	print("table says: %s %s" % [main.message, "ok" if main.message.begins_with("The table") else "WRONG"])
	quit()
