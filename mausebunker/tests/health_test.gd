# Headless check of sickness, medicine, coughing and the exit.
#   godot --headless --path mausebunker --script tests/health_test.gd
extends SceneTree

var main: Node
var frames := 0

func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func ok(good: bool, what: String) -> void:
	print("ok    " if good else "WRONG ", what)

func _process(_delta: float) -> bool:
	frames += 1
	var h = main.health
	var player: CharacterBody3D = main.player
	if frames == 10:
		ok(h.medicine.size() == 5 and h.exits.size() == 1, "map has 5 medicine boxes and 1 exit")
		for m in main.get_children():          # the monster stays put during this test
			if m.get_script() == load("res://monster.gd"):
				m.set_physics_process(false)
	if frames == 130:
		ok(h.sick > 0.0, "after 2 s you are a little sick: %.4f" % h.sick)
		ok(player.sick == h.sick, "the player feels it (slower, swaying view)")
		h.sick = 0.8
		player.global_position = h.medicine[0].global_position + Vector3(0, 0.9, 0)
	if frames == 140:
		ok(h.sick < 0.4, "medicine helps: 0.8 → %.2f" % h.sick)
		ok(h.medicine.size() == 4, "and the box is gone")
		h._coughing = 0.5
	if frames == 142:
		ok(main.crank.noise_radius() >= h.COUGH_LOUD, "a cough is noise: heard up to %d m" % main.crank.noise_radius())
		player.global_position = h.exits[0] + Vector3(0, 0.9, 0)
	if frames == 150:
		ok(h._done and main._caught, "at the exit: you escaped")
		return true
	return false
