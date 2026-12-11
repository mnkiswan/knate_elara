extends Level
## Castle Thornhold grounds — the Thornguard ambush and Knate's capture.
## Knate WINS the fight; Draegon then springs a thorn snare from the walls.
## (No scripted loss: the player is never asked to lose on purpose.)

var _captured := false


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
		Quests.set_text("rescue", "Reach the gates of Castle Thornhold.")
	Game.set_objective(marker("capture"))


func _process(_d: float) -> void:
	if _captured or player == null or Director.busy:
		return
	if player.global_position.distance_to(marker("capture")) < 380.0:
		_captured = true
		_capture()


func _capture() -> void:
	await Director.begin()
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Actor and not e.dead:
			e.queue_free()
	for m in ["amb_a", "amb_b", "amb_c"]:
		var g := spawn("thornguard", marker(m)) as Node2D
		FX.smoke(g.global_position, Color(0.3, 0.6, 0.3, 0.9), 22)
		g.set("aggro_range", 2000.0)
	Audio.sfx("ambush")
	Director.shake(0.4)
	await Director.emote(player, "!")
	await Director.say([
		"guard: Halt, outsider! By order of King Draegon, all who travel east are to be seized.",
		"knate/angry: Out of my way. I'm going through that gate whether you like it or not.",
		"guard: Bold words. Thornguard — take him!",
	])
	await Director.end()
	Quests.set_text("rescue", "Defeat the Thornguard at the gate.")
	await await_clear()
	await get_tree().create_timer(0.5, false).timeout
	# The snare — Draegon watches from the walls.
	await Director.begin()
	await Director.say([
		"knate/determined: …That's all of them. The gate's open.",
		"draegon: Not quite, grave-whisperer.",
		"knate/shock: Who—?! Up on the wall…",
		"draegon: Mortis told me a boy with a purple book might come knocking. Roots — bind him.",
	])
	Audio.sfx("ambush")
	Director.shake(0.9)
	for i in 8:
		var a := TAU * float(i) / 8.0
		FX.smoke(player.global_position + Vector2(cos(a), sin(a) * 0.5) * 120.0, Color(0.25, 0.5, 0.2, 0.95), 14, 0.9)
	player.flash(Color(0.4, 0.9, 0.3), 0.6)
	await Director.say([
		"narrator: Thorned roots burst from the ground and coil around Knate's arms, his legs, his sword.",
		"knate/angry: Let — me — GO!",
		"draegon: Take him below. I'll decide what Mortis pays for him.",
	])
	Audio.sfx("hit_heavy")
	await UI.fade_out(0.4)
	Audio.sfx("thud")
	await UI.narrate([
		"The roots squeezed until the world went dark.",
	], 1.6)
	await Director.end()
	Game.set_flag("captured")
	Game.goto_level("prison", "start", 0.2)
