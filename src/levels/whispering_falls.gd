extends Level
## Whispering Falls — catch three fish (reel-in minigame). Vipers lurk in the grass.

var _remarked := false


func _start() -> void:
	if Life.active():
		_remarked = true
		await Life.outing(self)
		return
	if Quests.is_done("fish"):
		set_exit("East", true)
		return
	if not Quests.is_active("fish"):
		Quests.start("fish", "Dinner, Part One", "Catch fish at the Whispering Falls.", 3)
	if not Game.flag("falls_intro"):
		Game.set_flag("falls_intro")
		await Director.begin()
		await Director.say([
			"elara/excited: Welcome to the Whispering Falls! Listen — you can hear the water telling secrets.",
			"knate/thinking: …It sounds like water.",
			"elara/annoyed: You have no imagination. Three fish, Knate. Look for the ripples near the banks.",
			"elara/worried: And watch the tall grass. Vipers love it here.",
		])
		await Director.end()
	Quests.quest_completed.connect(_on_quest_done)
	_guide_to_spot()


func _guide_to_spot() -> void:
	for n in ["Spot1", "Spot2", "Spot3"]:
		var sp := world.get_node_or_null(n)
		if sp and int(sp.get("fish_left")) > 0:
			Game.set_objective(sp.global_position)
			if not sp.caught.is_connected(_guide_to_spot):
				sp.caught.connect(_guide_to_spot)
			return
	Game.set_objective(null)


func _process(_d: float) -> void:
	if _remarked or player == null or Director.busy:
		return
	if player.global_position.distance_to(Vector2(2400, 420)) < 650.0:
		_remarked = true
		_waterfall_moment()


func _waterfall_moment() -> void:
	await Director.begin()
	await Director.pan(Vector2(2380, 420), 1.4)
	await Director.say([
		"knate/shock: Whoa… In Aldermere the only waterfall was the drain under the kitchens.",
		"elara/laugh: Hah! Then you've been living wrong, Knate-from-nowhere.",
		"knate/happy: …Maybe I have.",
	])
	await Director.end()


func _on_quest_done(id: String) -> void:
	if id != "fish":
		return
	set_exit("East", true)
	await Director.say([
		"elara/bliss: Three beauties! That's the main course sorted.",
		"elara/excited: Now dessert — wild cherries grow in the maze to the east.",
	])
	Quests.start("berries", "Dinner, Part Two", "Pick six handfuls of red cherries from the hedges.", 6)
