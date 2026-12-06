extends SceneTree
# Lights: E on the switch turns both lamps on (wired by signals in back_room.tscn), again off.
func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var person := Vector2i(22, 4)   # the 'o' in the back room
	var drawn = func(cell: Vector2i) -> String: return main.map_label.text.split("\n")[cell.y][cell.x]
	print("dark at start: person drawn as '%s' %s" % [drawn.call(person), "ok" if drawn.call(person) == " " else "WRONG"])
	main.player = Vector2(16.5, 6.5); main.facing = 0   # just below the switch, facing it
	main._interact()
	var lamps = [main.room.get_node("Lamp1"), main.room.get_node("Lamp2")]
	var on: bool = lamps.all(func(l): return l.is_on)
	print("after E: both lamps on %s, person drawn as '%s' %s — %s" % [on, drawn.call(person), "ok" if on and drawn.call(person) == "o" else "WRONG", main.message])
	main._interact()
	var off: bool = lamps.all(func(l): return not l.is_on)
	print("E again: both off %s, person '%s' %s" % [off, drawn.call(person), "ok" if off and drawn.call(person) == " " else "WRONG"])
	print("outside the room stays lit: '%s' %s" % [drawn.call(Vector2i(3, 2)), "ok" if drawn.call(Vector2i(3, 2)) == "Z" else "WRONG"])
	quit()
