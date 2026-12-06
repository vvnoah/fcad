extends SceneTree
# A day: the clock runs, butts land in the court, the bed naps before 20:00 and ends the day
# after, at 23:00 you fall asleep anyway, and E on the summary card starts a new morning.
func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	print("starts at 08:00 on day 1: %s %s" % [main.clock_text(), "ok" if main.clock_text() == "08:00" and main.day == 1 else "WRONG"])
	var before: int = main.butts_in_court()
	main._process(60.0)   # one real minute = 3 game hours
	print("three hours later: %s, butts %d -> %d %s" % [main.clock_text(), before, main.butts_in_court(), "ok" if main.clock_text() == "11:00" and main.butts_in_court() == before + 4 else "WRONG"])
	for i in 30:
		main._drop_butt()
	print("butts never pile past %d: %d %s" % [main.MAX_BUTTS, main.butts_in_court(), "ok" if main.butts_in_court() == main.MAX_BUTTS else "WRONG"])
	# Nap before bedtime: full energy, two hours gone.
	main.energy = 1
	main.player = Vector2(25.5, 10.5); main.facing = 1   # facing the bed
	main._interact()
	print("nap: energy %d at %s, day goes on %s" % [main.energy, main.clock_text(), "ok" if main.energy == 5 and main.clock_text() == "13:00" and not main.day_over else "WRONG"])
	# Bed after 20:00 ends the day and shows the card.
	main.minutes = 20 * 60 + 5
	main.litter = 3
	main._interact()
	print("bed after 20:00 ends day: %s" % ("ok" if main.day_over and main.day_card.visible else "WRONG"))
	print("card says: " + main.day_card_label.text.replace("\n", " / "))
	var at: Vector2 = main.player
	main.held = Vector2.RIGHT
	main._process(1.0)
	print("world waits while card is up: %s" % ("ok" if main.player == at and main.minutes == 20 * 60 + 5 else "WRONG"))
	main._interact()   # E: new morning
	print("E starts day 2 at 08:00: day %d %s %s" % [main.day, main.clock_text(), "ok" if main.day == 2 and main.clock_text() == "08:00" and not main.day_card.visible and main.litter == 0 else "WRONG"])
	# Stay up too late: you fall asleep where you stand.
	main.minutes = 22 * 60 + 59
	main._process(1.0)
	print("23:00 ends the day anyway: %s" % ("ok" if main.day_over else "WRONG"))
	quit()
