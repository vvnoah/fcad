# Headless check of peaceful mode:
#   by day:   a sunny morning, a tree, flowers, birds, no monster, not sick; grass you walk over, hedges that stop you
#   by night: the tree becomes a camera pole that looks around, the birds sleep and crickets chirp,
#             stars and fireflies come out, the lamps turn amber
#   godot --headless --path mausebunker --script tests/peace_test.gd
extends SceneTree

var main: Node
var frames := 0
var walk_from: Vector3

func _initialize() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	scene.get_script().peaceful = true      # static var: the switch the ⚙ menu flips
	main = scene
	root.add_child(main)

func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "WRONG", " ", what)

func birds() -> Node:
	return main.get_children().filter(func(n): return n.get_script() and n.get_script().resource_path.ends_with("birds.gd"))[0]

func _process(_delta: float) -> bool:
	frames += 1
	var dn = main.daynight
	if frames == 60:
		check(dn.hour > 9.4 and dn.hour < 10.0 and dn.speed == 1.0, "a morning, and the clock runs: " + dn.clock())
		check(main.health._say.text == "Een rustige ochtend.", "greeted: " + main.health._say.text)
		check(main.flicker.is_empty(), "nothing flickers")
		check(main.tree_nodes.size() == 1 and main.tree_nodes[0].visible, "by day: a tree in the courtyard")
		check(not main.camera_nodes[0].visible, "and no camera pole")
		check(main.health.sick == 0.0, "not sick")
		check(birds().birds.size() == 4, "four birds in the garden")
		check(main.monsters.is_empty(), "no monster in peace")
		var paint := main.get_children().filter(func(n): return n is MultiMeshInstance3D and n.name.begins_with("Paint"))
		check(paint.size() == 2 and paint[0].multimesh.instance_count > 100,
			"the walls are painted: a mint band and a yellow stripe (" + str(paint[0].multimesh.instance_count) + " pieces)")
		var flowers := main.get_children().filter(func(n): return n is MultiMeshInstance3D and not n.name.begins_with("Paint"))
		check(flowers.size() == 2 and flowers[0].multimesh.instance_count > 100,
			"flowers on stems (" + str(flowers[0].multimesh.instance_count) + ")")
		# walk west across the courtyard: the grass mustn't trip you, the hedge must stop you
		main.player.position = main.centre(17, 31, 1.0)
		main.player.yaw = PI / 2
		walk_from = main.player.position
		Input.action_press("move_forward")
	if frames == 600:
		Input.action_release("move_forward")
		var x: float = main.player.position.x
		check(walk_from.x - x > 3.0, "walked over the grass: " + str(snapped(walk_from.x - x, 0.1)) + " m")
		# the west wall is at map x = 9 (13.5–15 m); the hedge stands 0.6 m in front of it
		check(x > 15.6 and x < 16.6, "stopped by the hedge at x = " + str(snapped(x, 0.01)))
		check(birds().sung >= 1, "the birds sang " + str(birds().sung) + " songs")
		dn.command("time set midnight")
	if frames == 620:
		check(not main.tree_nodes[0].visible, "at midnight the tree is gone")
		check(main.camera_nodes[0].visible, "and a camera pole stands there")
		check(main.health._say.text == "Een rustige nacht.", "greeted: " + main.health._say.text)
		main.set_meta("turn", main._camera_heads[0].rotation.y)
		birds().sung = 0
		birds().chirps = 0
		var lamp: OmniLight3D = main.peace_lamps[0][0]
		check(lamp.light_color.is_equal_approx(main.night.NIGHT_LAMP), "the lamps are amber night-lights now")
		check(main.night.darkness == 1.0 and main.night._stars.visible, "stars over the courtyard")
	if frames == 900:
		check(not is_equal_approx(main._camera_heads[0].rotation.y, main.get_meta("turn")), "the camera looks around")
		check(birds().sung == 0, "the birds sleep")
		check(birds().chirps >= 1, "crickets chirp instead: " + str(birds().chirps))
		dn.command("time set day")
	if frames == 910:
		check(main.tree_nodes[0].visible and not main.camera_nodes[0].visible, "morning: the tree is back")
		var lamp: OmniLight3D = main.peace_lamps[0][0]
		check(lamp.light_color.is_equal_approx(main.peace_lamps[0][2]) and not main.night._stars.visible,
			"and the lamps are bright again, the stars gone")
		return true
	return false
