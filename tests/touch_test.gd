extends SceneTree
# Touch controls: pressing ▲ walks up and faces up; ^ circles the @, which stays put.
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
	var at: Vector2 = main.player_marker.position
	for f in 4:
		main.facing = f
		main._place_markers()
		var rel: Vector2 = main.facing_marker.position - at
		print("facing %d: ^ offset %s  rotation %d°  @ still %s" % [f, rel.round(), roundi(rad_to_deg(main.facing_marker.rotation)), "ok" if main.player_marker.position == at else "WRONG"])
	# E while walking: both buttons pressed at once (multi-touch)
	b["right"].pressed.emit()
	main.player = Vector2(13.5, 1.5); main.facing = 1   # '!' is at (14,1) in the court
	var before: int = main.litter
	b["act"].pressed.emit()
	print("E while holding ►: litter %d -> %d %s" % [before, main.litter, "ok" if main.litter == before + 1 else "WRONG"])
	quit()
