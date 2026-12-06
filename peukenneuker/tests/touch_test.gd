extends SceneTree
# Touch controls: pressing ▲ walks up and faces up; the pointer circles you, you stay put.
func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	main.touch = true                       # headless has no touchscreen; pretend
	root.add_child(main)
	await process_frame
	var b: Dictionary = main.touch_buttons
	print("buttons: ", b.keys())
	b["up"].pressed.emit()
	main._process(0.1)
	print("held after ▲ down: ", main.held, "  facing (0=up): ", main.facing, "  player: ", main.player)
	b["up"].released.emit()
	print("held after ▲ up: ", main.held)
	var at: Vector2 = main.player
	var tile: float = main.map_view.tile
	for f in 4:
		main.facing = f
		var rel: Vector2 = (main.map_view.facing_tip() - at * tile) / tile
		print("facing %d: pointer at %s tiles from you  you still %s" % [f, rel.snapped(Vector2(0.01, 0.01)), "ok" if main.player == at and rel.is_equal_approx(Vector2(main.DIRECTIONS[f]) * 0.95) else "WRONG"])
	# E while walking: both buttons pressed at once (multi-touch)
	b["right"].pressed.emit()
	main.player = Vector2(13.5, 1.5); main.facing = 1   # '!' is at (14,1) in the court
	var before: int = main.litter
	b["act"].pressed.emit()
	print("E while holding ►: litter %d -> %d %s" % [before, main.litter, "ok" if main.litter == before + 1 else "WRONG"])
	quit()
