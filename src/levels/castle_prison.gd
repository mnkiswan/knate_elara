extends Level
## Thornhold Dungeon — the Grimoire awakens. Summon the Dead Swordsman,
## break the bars, recover the skull sword and escape.

var bars: Barrier
var rack: Node2D
var guard_spawned := false
var broken_overlay: Sprite2D


func _setup() -> void:
	bars = Barrier.new()
	bars.size = Vector2(170, 120)
	bars.open_style = "shatter"
	bars.position = marker("bars")
	bars.is_open = Game.flag("bars_broken")
	world.add_child(bars)
	broken_overlay = Sprite2D.new()
	broken_overlay.texture = load("res://assets/levels/prison/bars_broken.png")
	broken_overlay.position = Vector2(2192.5, 1152.5)
	broken_overlay.z_index = -90
	broken_overlay.visible = Game.flag("bars_broken")
	add_child(broken_overlay)
	bars.opened.connect(func() -> void:
		broken_overlay.visible = true
		broken_overlay.modulate.a = 0.0
		create_tween().tween_property(broken_overlay, "modulate:a", 1.0, 0.15))
	# Weapon rack holding the skull sword
	rack = Node2D.new()
	rack.position = marker("rack")
	var s := Sprite2D.new()
	s.texture = load("res://assets/props/skull_sword.png")
	s.scale = Vector2(0.4, 0.4)
	s.rotation = 0.35
	s.position = Vector2(0, -70)
	rack.add_child(s)
	var it := Interactable.new()
	it.prompt = "Take your sword"
	it.prompt_height = 120.0
	it.one_shot = true
	rack.add_child(it)
	it.interacted.connect(_take_sword)
	world.add_child(rack)
	if Game.flag("sword_recovered"):
		rack.queue_free()
	_spawn_prisoner()


## Old Rook — a Tree-Folk prisoner in the next cell. Hints at the pylon puzzle.
func _spawn_prisoner() -> void:
	var rook := load("res://scenes/actors/villager_3.tscn").instantiate() as NPC
	rook.display_name = "Old Rook"
	rook.custom_talk = true
	add_actor(rook, Vector2(1150, 1270))
	rook.interact.radius = 330.0
	rook.interact.prompt = "Talk through the bars"
	rook.talked.connect(_on_rook)


func _on_rook(npc: NPC) -> void:
	UI.dialogue.name_override["villager"] = npc.display_name
	if Game.flag("met_rook"):
		await Director.say([
			"villager: Push each crystal onto a rune plate. Stuck? Touch the old stone and they'll all slide home again.",
		])
		UI.dialogue.name_override.erase("villager")
		return
	Game.set_flag("met_rook")
	await Director.say([
		"villager: Psst. Boy. That racket — was that you, breaking iron with a skeleton?",
		"knate/shock: You saw that?",
		"villager: I'm old, not blind. Name's Rook. Brannoch of Willowmere is my brother — tell him I'm still too stubborn to die.",
		"knate/worried: I'll get you out of there—",
		"villager: No time, and these bars are oak-iron. Listen instead. I've heard the guards grumbling for a year.",
		"villager: The way to the King's throne is sealed by rune plates in the crossroads beyond. Three crystals, three plates.",
		"villager: Push each crystal onto a plate. Never shove one into a corner — and if you do, touch the old stone. It puts them all back.",
		"knate/determined: Three crystals, three plates. Got it. I'll come back for you, Rook.",
		"villager: Ha! Bring an army of skeletons when you do.",
	])
	UI.dialogue.name_override.erase("villager")


func _start() -> void:
	player.armed = Game.flag("sword_recovered")
	if Game.flag("prison_escaped"):
		set_exit("East", true)
		return
	if Game.flag("bars_broken"):
		_after_break()
		return
	await Director.begin()
	player.play_anim("idle")
	await Director.wait(0.6)
	await Director.say([
		"knate/annoyed: Ugh… my head. Stone walls. Iron bars. Of course.",
		"knate/angry: And my sword's gone. Great.",
	])
	await Director.wait(0.4)
	Audio.sfx("heartbeat")
	FX.ring(player.global_position + Vector2(0, -80), 240.0, Color(0.7, 0.4, 1.0, 1.0), 0.8)
	player.flash(Color(0.7, 0.4, 1.0), 0.8)
	await Director.say([
		"narrator: The Grimoire slides out of Knate's bag on its own and falls open on the cold floor.",
		"grimoire: …bound… soul… CALL…",
		"knate/shock: The page from that night — the skeleton!",
	])
	# Summon the Dead Swordsman (first time — scripted)
	var sw: Node2D = load("res://scenes/actors/dead_swordsman.tscn").instantiate()
	sw.set("lifetime", 0.0)
	sw.set("scripted", true)
	add_actor(sw, marker("swordsman"))
	FX.smoke(sw.global_position, Color(0.55, 0.25, 0.95, 0.9), 40, 1.4)
	FX.ring(sw.global_position, 260.0)
	Audio.sfx("summon")
	Director.shake(0.5)
	await Director.wait(0.8)
	(sw as Actor).face(player)
	Audio.sfx("laugh")
	var pick := await Director.say([
		"swordsman: Hehehe! Heh-heh-HEHEHE!",
		"knate/shock: Gah! W-what ARE you?!",
		"swordsman: Hehe… heh.",
		"narrator: The skeleton just stands there, rattling, grinning, waiting. Its hollow eyes glow the same violet as the book.",
		"knate/thinking: It's… waiting for me? Like a soldier waiting for orders.",
		["Command him: \"Break the bars!\"", "Command him: \"...Dance?\""],
	])
	if pick == 1:
		var spin := create_tween()
		spin.tween_property((sw as Actor).sprite, "scale:x", -1.0, 0.15)
		spin.tween_property((sw as Actor).sprite, "scale:x", 1.0, 0.15)
		spin.tween_property((sw as Actor).sprite, "scale:x", -1.0, 0.15)
		spin.tween_property((sw as Actor).sprite, "scale:x", 1.0, 0.15)
		Audio.sfx("laugh")
		await spin.finished
		await Director.say(["swordsman: Hehe! Hehehe!", "knate/annoyed: …Okay. That was my fault. Now — break those bars!"])
	else:
		await Director.say(["knate/determined: You there — break those bars!"])
	await Director.walk(sw, marker("bars") + Vector2(0, 110), 300.0)
	(sw as Actor).set_facing(Vector2.UP)
	(sw as Actor).play_anim("attack", true)
	Audio.sfx("swing")
	await Director.wait(0.25)
	bars.open()
	Game.set_flag("bars_broken")
	await Director.wait(0.5)
	(sw as Actor).face(player)
	Audio.sfx("laugh")
	await Director.say(["swordsman: Hehehe!"])
	sw.call("vanish")
	await Director.wait(0.6)
	Game.set_flag("grimoire_awakened")
	player.can_summon = true
	Game.necro = 100.0
	Game.necro_changed.emit(Game.necro, Game.necro_max)
	UI.hud.refresh_hints()
	await Director.say([
		"knate/excited: The Grimoire… it answered me. The dead answer me.",
		"knate/determined: Alright, bony. Let's get out of here — and get my sword back.",
	])
	await Director.end()
	UI.toast("New power: Summon the Dead Swordsman — " + UI.key_label("summon") + ". Strikes refill the Grimoire.", ThemeBuilder.GOLD)
	_after_break()


func _after_break() -> void:
	Quests.start("escape", "Escape the Dungeon", "Find your sword and break out of Thornhold's dungeon.")
	if not Game.flag("sword_recovered"):
		Game.set_objective(marker("rack"))
	if Game.flag("sword_recovered"):
		_spawn_guard()


func _take_sword(_b: Node) -> void:
	Game.set_flag("sword_recovered")
	Game.set_objective(null)
	player.armed = true
	Audio.sfx("pickup")
	FX.hit_spark(rack.global_position + Vector2(0, -70), Color(0.8, 0.6, 1.0), true)
	rack.queue_free()
	await Director.say(["knate/grin: There you are. Now I can actually hit back."])
	UI.toast("Sword recovered!", ThemeBuilder.LEAF)
	_spawn_guard()


func _spawn_guard() -> void:
	if guard_spawned:
		return
	guard_spawned = true
	var g := spawn("thornguard", marker("guard"))
	g.set("aggro_range", 2000.0)
	await Director.say(["guard: The prisoner's loose! Stop him!"])
	await await_clear()
	Game.set_flag("prison_escaped")
	Quests.complete("escape")
	set_exit("East", true)
	Quests.set_text("rescue", "Find a way through the castle to the Forest King.")
	UI.toast("The way east is open.", ThemeBuilder.GOLD)
