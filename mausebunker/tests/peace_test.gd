# Headless check of peaceful mode: build the bunker with peaceful on and see that
# it's a still morning, the lamp post became a tree, and nothing flickers.
#   godot --headless --path mausebunker --script tests/peace_test.gd
extends SceneTree

var main: Node
var frames := 0
var walking := false
var walk_from: Vector3

func _initialize() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	scene.get_script().peaceful = true      # static var: the switch the ☀ button flips
	main = scene
	root.add_child(main)

func _process(_delta: float) -> bool:
	frames += 1
	if frames < 60:
		return false
	if walking:
		if frames < 600:   # long enough to reach the west hedge
			return false
		var x: float = main.player.position.x
		# the west wall is at map x = 9 (13.5–15 m); the hedge stands 0.6 m in front of it
		print("ok   " if walk_from.x - x > 3.0 else "WRONG", " walked over the grass: ", snapped(walk_from.x - x, 0.1), " m")
		print("ok   " if x > 15.0 + 0.6 and x < 16.6 else "WRONG", " stopped by the hedge at x = ", snapped(x, 0.01))
		var birds = main.get_children().filter(func(n): return n.get_script() and n.get_script().resource_path.ends_with("birds.gd"))
		print("ok   " if birds[0].sung >= 1 else "WRONG", " the birds sang ", birds[0].sung, " songs meanwhile")
		return true
	var dn = main.daynight
	print("ok   " if dn.hour == 9.5 and dn.speed == 0.0 else "WRONG", " morning that stays: ", dn.clock())
	print("ok   " if main.flicker.is_empty() else "WRONG", " nothing flickers (", main.flicker.size(), ")")
	var trunks := main.get_children().filter(func(n): return n is StaticBody3D and n.get_child(0).mesh is CylinderMesh)
	print("ok   " if trunks.size() == 1 else "WRONG", " a tree in the courtyard (", trunks.size(), " trunk)")
	print("ok   " if main.health.sick == 0.0 else "WRONG", " not sick after a second: ", main.health.sick)
	var birds = main.get_children().filter(func(n): return n.get_script() and n.get_script().resource_path.ends_with("birds.gd"))
	print("ok   " if birds.size() == 1 and birds[0].birds.size() == 4 else "WRONG", " four birds in the garden")
	print("ok   " if main.monsters.is_empty() else "WRONG", " no monster in peace")
	var flowers := main.get_children().filter(func(n): return n is MultiMeshInstance3D)
	print("ok   " if flowers.size() == 2 and flowers[0].multimesh.instance_count > 100 else "WRONG",
		" flowers in the grass (", flowers[0].multimesh.instance_count if flowers else 0, ")")
	# walk across the courtyard: the grass mustn't trip you, the hedges must stop you
	var p: CharacterBody3D = main.player
	p.position = main.centre(17, 31, 1.0)
	p.yaw = PI / 2                       # west, toward the hedge along the west wall
	walk_from = p.position
	Input.action_press("move_forward")
	walking = true
	return false
