extends Level
## Bramble Maze — gather six berries from the bushes hidden in the hedges.


func _start() -> void:
	if Life.active():
		await Life.outing(self)
		return
	if not Quests.is_active("berries") and not Quests.is_done("berries"):
		Quests.start("berries", "Dinner, Part Two", "Gather bramble-berries in the hedge maze.", 6)
	if Quests.is_done("berries"):
		set_exit("East", true)
		return
	if not Game.flag("maze_intro"):
		Game.set_flag("maze_intro")
		await Director.begin()
		await Director.say([
			"knate/worried: A maze? Made of… bushes?",
			"elara/happy: The Tree-Folk grew it to keep the berries safe from deer. It mostly keeps out deer.",
			"knate/annoyed: Mostly?",
			"elara/laugh: Sometimes it keeps out boys from nowhere too. Six berries — follow the red ones!",
		])
		await Director.end()
	Quests.quest_completed.connect(_on_done)


func _on_done(id: String) -> void:
	if id != "berries":
		return
	set_exit("East", true)
	await Director.say([
		"elara/bliss: Perfect! Fish, berries… tonight we feast.",
		"elara/default: Home is on the far side of Willowmere. I'll show you everything on the way — everyone will want to meet you.",
		"knate/worried: Everyone?",
		"elara/laugh: Everyone. Brace yourself. First stop: the River Bridge gardens, just east.",
	])
	Heartwood.begin_tour()
