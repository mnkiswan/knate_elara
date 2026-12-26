extends Level
## Thorn frees Knate. Recover the skull sword and escape.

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
		"villager: Psst. Boy. Those roots that tore the bars out… was that one of my people?",
		"knate/shock: Thorn. You saw him?",
		"villager: I'm old, not blind. Name's Rook. Brannoch of Willowmere is my brother — tell him I'm still too stubborn to die.",
		"knate/worried: I'll get you out of there—",
		"villager: No time, and these bars are oak-iron. Listen instead. I've heard the guards grumbling for a year.",
		"villager: The way to the King's throne is sealed by rune plates in the crossroads beyond. Three crystals, three plates.",
		"villager: Push each crystal onto a plate. Never shove one into a corner — and if you do, touch the old stone. It puts them all back.",
		"knate/determined: Three crystals, three plates. Got it. I'll come back for you, Rook.",
		"villager: Tell Thorn to bring a bigger tree!",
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
		"knate/worried: They took my sword. I can't even get out of this cell.",
		"knate/angry: Hey! DRAEGON! You overgrown hedge! Open this door and fight me!",
		"knate/worried: Elara… I'm sorry.",
	])
	var entry := marker("thorn_entry")
	Audio.sfx("stone_drag")
	Director.shake(0.25)
	FX.dust(entry, Color(0.65, 0.51, 0.35), 18)
	player.face(entry - player.global_position)
	await Director.wait(0.6)
	FX.smoke(entry, Color(0.35, 0.55, 0.25, 0.95), 26, 1.1)
	FX.ring(entry, 145.0, ThemeBuilder.LEAF, 0.65)
	var thorn := spawn("thorn_npc", entry) as NPC
	thorn.interact.set_enabled(false)
	thorn.face(player)
	player.face(thorn)
	thorn.modulate.a = 0.0
	thorn.position.y += 55.0
	var rise := create_tween().set_parallel()
	rise.tween_property(thorn, "position:y", entry.y, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	rise.tween_property(thorn, "modulate:a", 1.0, 0.4)
	await rise.finished
	await Director.say([
		"thorn: Save that apology for Elara. She'll want to hear it herself.",
		"knate/shock: Thorn! How did you find me?",
		"thorn: I put an ear to the roots. Heard you kicking that door halfway across the forest.",
		"knate/grin: Did you hear what I called the king?",
		"thorn: So did half the forest. Stand back.",
	])
	await Director.walk(thorn, marker("bars") + Vector2(0, 110), 260.0)
	thorn.face(Vector2.UP)
	player.face(thorn)
	await _break_bars()
	thorn.face(player)
	await Director.say([
		"thorn: Your sword's on the rack down the hall. I'll draw the patrol away.",
		"knate/worried: What if they catch you?",
		"thorn: Then it's your turn to break me out. Meet me at the crossroads.",
	])
	FX.smoke(thorn.global_position, Color(0.35, 0.55, 0.25, 0.95), 26, 1.1)
	Audio.sfx("unsummon", -4.0)
	await create_tween().tween_property(thorn, "modulate:a", 0.0, 0.35).finished
	thorn.queue_free()
	Audio.sfx("heartbeat")
	FX.ring(player.global_position + Vector2(0, -80), 180.0, Color(0.7, 0.4, 1.0), 0.8)
	if Game.story_mode():
		await Director.say(["narrator: Violet ink spreads across the first page. A soldier kneels, offering the broken half of his blade.",
			"knate/shock: You were there. In the garden.",
			"knate/thinking: Grandfather said never to take what isn't given.",
			"narrator: The soldier bows his head and places the hilt in Knate's hand.",
			"knate/determined: Then fight beside me."])
		Game.set_flag("bound_dead_swordsman")
	else:
		await Director.say(["narrator: The Grimoire stirs in Knate's bag. Three seals glow faintly on the page."])
	Game.set_flag("grimoire_awakened")
	player.can_summon = not player.available_souls().is_empty()
	Game.necro = 100.0
	Game.necro_changed.emit(Game.necro, Game.necro_max)
	UI.hud.refresh_hints()
	await Director.end()
	if Game.story_mode():
		UI.toast("Press " + UI.key_label("summon") + " to call the Swordsman. Strike enemies to restore energy.", ThemeBuilder.GOLD)
	else:
		UI.toast("Open the Grimoire at the castle shrines to bind souls.", ThemeBuilder.GOLD)
	_after_break()


func _break_bars() -> void:
	Audio.sfx("stone_drag")
	var roots := Node2D.new()
	roots.position = marker("bars")
	world.add_child(roots)
	for side in [-1, 1]:
		var vine := Line2D.new()
		vine.width = 11.0
		vine.default_color = Color("78974c")
		vine.joint_mode = Line2D.LINE_JOINT_ROUND
		vine.points = PackedVector2Array([Vector2(75, 8), Vector2(42, -35), Vector2(75, -58),
			Vector2(24, -85), Vector2(32, -112), Vector2(83, -139), Vector2(90, -180)])
		vine.scale = Vector2(side, 0.0)
		roots.add_child(vine)
		var t := vine.create_tween()
		t.tween_property(vine, "scale:y", 1.0, 0.7)
		t.tween_property(vine, "position:x", side * 62.0, 0.2)
		t.tween_property(vine, "scale:y", 0.0, 0.35)
	await Director.wait(0.75)
	bars.open()
	Game.set_flag("bars_broken")
	await Director.wait(0.6)
	roots.queue_free()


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
