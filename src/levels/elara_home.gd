extends Level
## Elara's Glade — a meal, a montage of peaceful seasons… and the night
## Mortis's dead soldiers come for the girl who cooks the finest food in the realm.

var elara_npc: NPC


func _party() -> Array:
	if Game.flag("abducted"):
		return ["knate", ""]
	if Life.active():
		return Life.party()
	return ["elara", "knate"]


func _start() -> void:
	if Game.flag("abducted"):
		set_exit("East", true)
		set_tint(Color(0.55, 0.55, 0.85), 0.01)
		return
	if Life.active():
		await Life.home(self)
		return
	if Game.flag("life_over"):
		await _final_evening()
		return
	Quests.complete("home")
	await Director.begin()
	var g := marker("gate")
	await Director.walk_all([[player, [g, g + Vector2(300, -500), marker("elara_seat") + Vector2(0, 60)]], [buddy, [g + Vector2(-60, 40), g + Vector2(240, -460), marker("knate_seat") + Vector2(0, 60)]]])
	player.face(buddy)
	buddy.face(player)
	await Director.say([
		"elara/excited: Here we are — home sweet tree! Sit, sit. I'll cook.",
		"knate/worried: Can I help?",
		"elara/annoyed: Have you ever cooked anything?",
		"knate/thinking: …I once watched the royal cooks boil an egg.",
		"elara/laugh: Sit.",
	])
	await Director.walk(player, marker("cook"))
	await UI.fade_out(0.8)
	Audio.sfx("sizzle")
	await UI.narrate([
		"River-fish, crisped over applewood. Bramble-berries simmered with wild honey.",
		"Elara cooked the way other people sing — without thinking, with her whole heart.",
	], 1.8)
	player.global_position = marker("elara_seat")
	player.face(buddy)
	_food_on_table()
	await UI.fade_in(0.8)
	await Director.say([
		"narrator: Knate takes one bite. Then another. Then he stops, and his eyes go very wide.",
		"knate/shock: This is…",
		"elara/worried: Too salty? Too sweet? Be honest!",
		"knate/laugh: This is the best thing I have ever eaten. In two whole worlds!",
		"elara/flustered: W-well. Obviously. I'm the best cook in Willowmere.",
		"knate/happy: …Thank you, Elara. For everything today.",
		"elara/bliss: Eat up, Knate-from-nowhere. You live here now.",
		"narrator: Later, Elara presses a little corked flask into his hands. It smells of berries and wild honey.",
		"elara/default: Sweet Fresh Water. Gran's recipe. If you ever get hurt out there — one sip.",
		"elara/thinking: Gran used to say good food feeds more than the living. I never knew what she meant.",
	])
	Game.add_item("water")
	await UI.fade_out(1.0)
	Audio.play_music("hearth", 1.0)
	await UI.narrate([
		"That night, Knate slept under a roof of living leaves.",
		"For the first time since the night of fire, he did not dream of it.",
	], 2.0)
	Life.begin()
	Game.goto_level("home", "start", 0.05)


## After the four playable seasons: the original montage, then Mortis comes.
func _final_evening() -> void:
	player.global_position = marker("cook")
	buddy.global_position = marker("knate_after")
	buddy.reset_trail()
	set_tint(Color(1.0, 0.72, 0.55), 0.01)
	camera.snap_to_target()
	Audio.play_music("hearth", 1.0)
	await UI.narrate([
		"Days became weeks. Weeks became seasons.",
		"Knate stopped searching the sky for a way home.",
		"He learned the name of every tree in the Heartwood… and the tune Elara hummed while she cooked.",
		"For the first time since the night of fire, he was happy.",
	], 2.0)
	await _abduction()


func _food_on_table() -> void:
	var f := Sprite2D.new()
	f.texture = load("res://assets/props/fish.png")
	f.scale = Vector2(0.45, 0.45)
	f.position = marker("table") + Vector2(-30, -60)
	f.z_index = 2
	world.add_child(f)
	var b := Sprite2D.new()
	b.texture = load("res://assets/props/berry.png")
	b.scale = Vector2(0.35, 0.35)
	b.position = marker("table") + Vector2(40, -66)
	b.z_index = 2
	world.add_child(b)
	FX.soul(marker("table") + Vector2(0, -60), Color(1, 1, 1, 0.5))


func _abduction() -> void:
	Audio.play_music("", 2.0)
	await Director.say([
		"elara/default: Hmm-hm-hmm… Knate, set the table! Mushroom stew tonight.",
		"knate/happy: Already on it!",
	])
	set_tint(Color(0.45, 0.42, 0.75), 3.0)
	await Director.wait(1.2)
	# The Grimoire stirs
	Audio.sfx("heartbeat")
	FX.ring(buddy.global_position + Vector2(0, -80), 260.0, Color(0.7, 0.4, 1.0, 1.0), 0.8)
	buddy.flash(Color(0.7, 0.4, 1.0), 0.6)
	await Director.emote(buddy, "!")
	await Director.say(["knate/shock: The book — it's burning cold in my bag. Something's wrong…"])
	# Dead soldiers march in
	Audio.play_music("grimoire", 1.0)
	var soldiers: Array[NPC] = []
	var kinds := ["dead_spearman_npc", "dead_archer_npc", "dead_spearman_npc"]
	var targets := [marker("soldier_a"), marker("soldier_b"), marker("soldier_c")]
	for i in 3:
		var s := spawn(kinds[i], marker("east_in") + Vector2(i * 70, i * 90)) as NPC
		s.interact.set_enabled(false)
		s.modulate = Color(1, 1, 1, 0)
		create_tween().tween_property(s, "modulate:a", 1.0, 0.6)
		FX.smoke(s.global_position, Color(0.2, 0.6, 0.9, 0.8), 16)
		soldiers.append(s)
	Audio.sfx("summon")
	await Director.pan(marker("table") + Vector2(400, 200), 1.2)
	var pairs := []
	for i in 3:
		pairs.append([soldiers[i], targets[i]])
	await Director.walk_all(pairs, 260.0)
	await Director.say([
		"mortis: …The cook. The master hungers for her cooking.",
		"elara/shock: W-who are you?! Get out of my garden!",
		"mortis: Take her.",
		"knate/angry: ELARA! Get behind me!",
	])
	await Director.walk(buddy, player.global_position + Vector2(-100, 30), 520.0)
	# A skeleton swordsman lunges — Knate breaks its blade. This is the soul
	# the Grimoire binds: souls are earned, never given.
	var sw: Node2D = load("res://scenes/actors/dead_swordsman.tscn").instantiate()
	sw.set("lifetime", 0.0)
	sw.set("scripted", true)
	add_actor(sw, buddy.global_position + Vector2(260, -40))
	sw.modulate = Color(1, 1, 1, 0)
	FX.smoke(sw.global_position, Color(0.2, 0.6, 0.9, 0.8), 18)
	create_tween().tween_property(sw, "modulate:a", 1.0, 0.3)
	(sw as Actor).face(buddy)
	buddy.face(sw)
	await Director.wait(0.35)
	(buddy as Actor).play_anim("attack", true)
	Audio.sfx("swing")
	await Director.wait(0.2)
	Audio.sfx("hit_heavy")
	FX.hit_spark(sw.global_position + Vector2(0, -90), Color(0.8, 0.9, 1.0))
	Director.shake(0.4)
	Director.flash(Color(0.75, 0.5, 1.0), 0.25)
	await Director.say([
		"narrator: Knate's blade meets the skeleton's sword — and snaps it clean in two.",
		"narrator: The dead soldier crumbles. A thread of violet light slides out of the bones… and into Knate's bag.",
	])
	FX.soul(sw.global_position + Vector2(0, -60), Color(0.7, 0.4, 1.0, 0.8))
	sw.call("vanish")
	await Director.wait(0.4)
	# Knate is struck down
	Audio.sfx("hit_heavy")
	Director.shake(0.7)
	Director.flash(Color(0.6, 0.8, 1.0), 0.4)
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(buddy, "global_position", buddy.global_position + Vector2(-260, 60), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(buddy.sprite, "rotation", deg_to_rad(-85), 0.35)
	await t.finished
	FX.dust(buddy.global_position, Color(0.5, 0.5, 0.6, 0.7), 14)
	await Director.say([
		"elara/cry: KNATE!",
		"mortis: The boy is nothing. Bring the girl to the Dead Lands.",
	])
	# Soldiers and Elara vanish in black smoke
	for s in soldiers:
		FX.smoke(s.global_position, Color(0.1, 0.1, 0.2, 0.95), 30, 1.3)
	FX.smoke(player.global_position, Color(0.1, 0.1, 0.2, 0.95), 30, 1.3)
	Audio.sfx("unsummon")
	var vt := create_tween().set_parallel()
	for s in soldiers:
		vt.tween_property(s, "modulate:a", 0.0, 0.8)
	vt.tween_property(player, "modulate:a", 0.0, 0.8)
	await vt.finished
	for s in soldiers:
		s.queue_free()
	await Director.wait(0.8)
	# A page writes itself
	await Director.say([
		"narrator: In the silence, the Grimoire falls open by itself.",
		"narrator: Ink bleeds across the first empty page — a grinning skeleton with a broken sword. The one Knate struck down.",
		"grimoire: …one… soul… bound…",
	])
	await UI.fade_out(0.8)
	# Thorn arrives — switch control to Knate
	var kpos := buddy.global_position
	buddy.queue_free()
	buddy = null
	var k := switch_player("knate", kpos + Vector2(40, 0))
	k.face(Vector2.RIGHT)
	var thorn := spawn("thorn_npc", marker("thorn_stop") + Vector2(-500, 300)) as NPC
	thorn.interact.set_enabled(false)
	camera.snap_to_target()
	set_tint(Color(0.55, 0.55, 0.85), 0.01)
	await UI.fade_in(1.0)
	await Director.walk(thorn, k.global_position + Vector2(-130, 40), 420.0)
	thorn.face(k)
	k.face(thorn)
	await Director.say([
		"thorn: Knate! Are you hurt? I saw smoke over the glade—where's Elara?",
		"knate/cry: They took her. Skeletons… dead men in armour. They said their master hungers for her cooking.",
		"thorn: Mortis. The Dead Soldiers' King. I thought those were just stories to scare children…",
		"thorn: They say he steals the finest cooks in every realm and drags them to the Dead Lands. Nobody comes back.",
		"knate/determined: Then I'll be the first to bring someone back.",
		"thorn: The Dead Lands lie beyond the forest, past the Frostveil snows and the Shattered Sea.",
		"thorn: And the only road east runs through Castle Thornhold — the Forest King's castle. Draegon serves Mortis now.",
		"knate/angry: I don't care who he serves.",
		"thorn: …You really mean it. Then take these. Elara brewed them this morning — from the berries you two picked.",
		"narrator: Thorn presses two corked flasks into Knate's hands. They smell of bramble-berries and wild honey.",
		"thorn: Sweet Fresh Water. One sip and your wounds close like bark over a cut. Don't waste it.",
		"knate/worried: She was always looking after me… even now.",
		"thorn: Go, then. I'll warn the Elder and gather the Tree-Folk. Be careful, Knate.",
		"knate/determined: Hold on, Elara. I'm coming.",
	])
	# Thorn's gift opens a third flask slot, so both flasks fit beside Elara's.
	Game.add_flask_slot()
	Game.add_item("water", 2)
	Audio.sfx("pickup")
	UI.toast("Got 2× Sweet Fresh Water (%d/%d flasks) — press " % [Game.item_count("water"), Game.flask_slots()] + UI.key_label("drink") + " to drink and restore 3 hearts.", ThemeBuilder.LEAF)
	await Director.end()
	Game.set_flag("abducted")
	Game.set_flag("has_sword")
	set_exit("East", true)
	Quests.start("rescue", "Rescue Elara", "Follow the eastern road to Willowmere Market. Take its south exit toward the castle.")
	Audio.play_music("journey", 2.0)
	await UI.chapter_card("Chapter II", "The Grimoire Awakens", 2.0)
	Game.save_game()
