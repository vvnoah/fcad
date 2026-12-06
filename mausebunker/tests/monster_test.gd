# Headless check of the crank lamp and the monster.
#   godot --headless --path mausebunker --script tests/monster_test.gd
# Light drains · cranking charges, is loud and slows you · the monster finds a route,
# hears you crank in the dark and comes closer · close enough = caught.
extends SceneTree

var main: Node
var monster: CharacterBody3D
var frames := 0
var battery_at_start := 0.0
var dist_at_crank := 0.0

func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func ok(good: bool, what: String) -> void:
	print("ok    " if good else "WRONG ", what)

func _process(_delta: float) -> bool:
	frames += 1
	var crank = main.crank
	var player: CharacterBody3D = main.player
	if frames == 5:
		monster = main.get_children().filter(func(n): return n.get_script() == load("res://monster.gd"))[0]
		battery_at_start = crank.battery
	if frames == 125:   # about 2 seconds with the light on
		ok(crank.battery < battery_at_start, "light on drains the battery: %.3f → %.3f" % [battery_at_start, crank.battery])
		ok(crank.noise_radius() == 0.0, "standing still is silent")
		var r: Array = monster.route(monster.cell_of(monster.global_position), monster.cell_of(player.global_position))
		ok(r.size() > 10, "monster finds a route to you through the corridors: %d cells" % r.size())
		# Put the monster 10 cells (15 m) west in your corridor, light off: too far to see you in the dark.
		crank.on = false
		monster.global_position = main.centre(16, 7, 1.1)
		monster.path.clear()
		monster.state = monster.WANDER
		dist_at_crank = monster.global_position.distance_to(player.global_position)
		Input.action_press("crank")
	if frames == 130:
		ok(crank.cranking and crank.noise_radius() == crank.LOUD_CRANK, "cranking is loud: heard up to %d m" % crank.LOUD_CRANK)
		ok(crank.slow < 1.0, "cranking slows you down")
	if frames == 250:   # 2 more seconds of cranking
		ok(crank.battery > battery_at_start - 0.05, "cranking charged the battery: %.2f" % crank.battery)
		var d := monster.global_position.distance_to(player.global_position)
		ok(monster.state != monster.WANDER, "the monster heard you (state %d)" % monster.state)
		ok(d < dist_at_crank - 2.0, "and it came closer: %.1f m → %.1f m" % [dist_at_crank, d])
		Input.action_release("crank")
		monster.global_position = player.global_position + Vector3(0.6, 0.2, 0)
	if frames == 260:
		ok(main._caught, "close enough: caught")
		return true
	return false
