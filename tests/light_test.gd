extends SceneTree
# Lights: E on the kitchen switch turns both lamps on (wired by signals in kitchen.tscn), again off.
func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var spot := Vector2i(2, 9)   # a kitchen floor tile
	var drawn = func(cell: Vector2i) -> String: return main.map_label.text.split("\n")[cell.y][cell.x]
	print("dark at start: kitchen floor drawn as '%s' %s" % [drawn.call(spot), "ok" if drawn.call(spot) == " " else "WRONG"])
	main.player = Vector2(4.5, 10.5); main.facing = 2   # just in from the side door, facing the switch
	main._interact()
	var lamps = [main.room.get_node("Lamp1"), main.room.get_node("Lamp2")]
	var on: bool = lamps.all(func(l): return l.is_on)
	print("after E: both lamps on %s, floor drawn as '%s' %s — %s" % [on, drawn.call(spot), "ok" if on and drawn.call(spot) == "." else "WRONG", main.message])
	main._interact()
	var off: bool = lamps.all(func(l): return not l.is_on)
	print("E again: both off %s, floor '%s' %s" % [off, drawn.call(spot), "ok" if off and drawn.call(spot) == " " else "WRONG"])
	print("outside the kitchen stays lit: '%s' %s" % [drawn.call(Vector2i(7, 5)), "ok" if drawn.call(Vector2i(7, 5)) == "D" else "WRONG"])
	quit()
