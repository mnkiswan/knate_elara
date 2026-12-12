extends Level


func _start() -> void:
	if not Game.flag("grounds_intro"):
		Game.set_flag("grounds_intro")
		await Director.begin()
		await Director.pan(marker("gate") + Vector2(0, 300), 2.0, 0.85)
		await Director.say([
			"knate/thinking: Castle Thornhold. The Forest King's fortress…",
			"knate/determined: The road east runs straight through those gates.",
		])
		await Director.end()
	Quests.set_text("rescue", "Enter the castle courtyard through the north gate.")
	Game.set_objective(marker("door_Courtyard", marker("gate")))


