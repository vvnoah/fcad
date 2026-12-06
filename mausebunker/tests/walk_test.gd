# Headless check: build the bunker, let the player stand for 2 seconds, walk west for 2,
# then try the time commands from the console.
#   godot --headless --path mausebunker --script tests/walk_test.gd
# ok = standing on the floor (didn't fall out of the world) and walking moved you west.
extends SceneTree

var main: Node
var frames := 0
var start: Vector3

func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func _process(_delta: float) -> bool:
	frames += 1
	var player: CharacterBody3D = main.get_children().filter(func(n): return n is CharacterBody3D)[0]
	if frames == 120:
		start = player.position
		print("ok   " if abs(start.y - 0.9) < 0.2 else "WRONG", " standing on the floor, y = ", start.y)
		Input.action_press("move_forward")
	if frames == 240:
		var moved := start.x - player.position.x
		print("ok   " if moved > 3.0 else "WRONG", " walked west ", snapped(moved, 0.1), " m")
		print("lamps: ", main.flicker.size(), " flickering")
		var dn = main.daynight
		var said: String = dn.command("time set day")
		print("ok   " if dn.hour == 8.0 else "WRONG", " /time set day → ", said)
		said = dn.command("/time set 13.5")
		print("ok   " if said == "time set to 13:30" else "WRONG", " time set 13.5 → ", said)
		said = dn.command("time set noon")
		print("ok   " if dn.sun.visible and dn.sun.light_energy > 1.0 else "WRONG", " noon: sun up, energy ", dn.sun.light_energy)
		said = dn.command("time set midnight")
		print("ok   " if not dn.sun.visible else "WRONG", " midnight: no sun")
		said = dn.next_part()
		print("ok   " if said == "time set to 08:00" else "WRONG", " TIME button after midnight → ", said)
		print("ok   " if dn.command("time set 25").begins_with("time set day |") else "WRONG", " time set 25 is refused")
		print("ok   " if dn.command("time speed 60") == "time speed 60" and dn.speed == 60.0 else "WRONG", " time speed 60")
		return true
	return false
