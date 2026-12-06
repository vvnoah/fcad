extends SceneTree
# The 3D house follows the text map: every map cell has a 3D block (or nothing for " "),
# and when the map changes (butt picked up, door opened, light on) the 3D cell is rebuilt.
func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var house: House3D = main.house
	var shows = func(cell: Vector2i) -> Array: return house.built[cell]["key"]

	var cells: int = main.world.size() * main.world[0].size()
	print("every cell built: %d of %d %s" % [house.built.size(), cells, "ok" if house.built.size() == cells else "WRONG"])
	print("starts in 3D with the minimap: %s" % ("ok" if house.visible and main.minimap.visible and not main.map_view.visible else "WRONG"))

	# Pick up the butt at (14, 1): stand left of it, face right, E.
	var butt := Vector2i(14, 1)
	main.player = Vector2(13.5, 1.5); main.facing = 1
	main._interact()
	house.sync()
	print("butt picked up, 3D shows court: %s %s" % [shows.call(butt)[0], "ok" if shows.call(butt)[0] == ":" else "WRONG"])

	# Open the kitchen door at (5, 10).
	main.player = Vector2(6.5, 10.5); main.facing = 3
	main._interact()
	house.sync()
	print("door opened, 3D shows a gap: %s" % ("ok" if shows.call(Vector2i(5, 10))[0] == "=" else "WRONG"))

	# Kitchen floor is dark in 3D too, until the switch is flipped.
	var floor_cell := Vector2i(2, 9)
	var dark_before: bool = shows.call(floor_cell)[1] == MapView.DARK
	main.room.thing_at(Vector2i(4, 11)).interact()
	house.sync()
	var lit_after: bool = shows.call(floor_cell)[1] != MapView.DARK
	print("kitchen dark, then lit after the switch: %s" % ("ok" if dark_before and lit_after else "WRONG"))

	main.set_view_3d(false)
	print("M / 2D button shows the flat map: %s" % ("ok" if not house.visible and main.map_view.visible and not main.minimap.visible else "WRONG"))
	quit()
