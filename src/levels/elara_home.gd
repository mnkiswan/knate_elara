extends Level
## Elara's Glade — a meal, 52 days together… and the night
## Mortis's dead soldiers come for the girl who cooks the finest food in the realm.

var elara_npc: NPC


func _party() -> Array:
	if Game.flag("first_supper","") == "bedtime":
		return ["knate","elara"]
	if Game.flag("abducted"):
		return ["knate", ""]
	if Life.active():
		return Life.party()
	return ["elara", "knate"]


func _setup() -> void:
	if Game.story_mode() and Life.ongoing() and not Life.free_time():
		return
	if Life.pending() and Life.day() == 2 and int(Game.flag("activity_2",0)) < 2:
		return
	if Game.flag("abducted") or Life.resting() or (Life.active() and Life.step() != "evening"):
		HomeLife._spot(self, marker("door"), "Enter home", func() -> void:
			Game.goto_level("living_room", "start", 0.4))


func _start() -> void:
	if Game.flag("abducted"):
		set_exit("East", true)
		set_tint(Color(0.55, 0.55, 0.85), 0.01)
		return
	if Life.active():
		await Life.home(self)
		return
	if Life.resting():
		await Life.free_home(self)
		if Life.free_time() and int(Game.flag("farm_minutes",420)) < 720 and int(Game.flag("breakfast_day",0)) != Life.day():
			var place := HomeLife._spot(self,marker("table")+Vector2(0,145),"Breakfast together",breakfast)
			place.add_to_group("breakfast")
		return
	if Game.flag("life_over"):
		await _final_evening()
		return
	Quests.complete("home")
	if Game.flag("tour_started") and not Game.flag("tour_home"):
		Heartwood.advance("tour_home")
	if Game.flag("first_supper","") == "bedtime":
		set_tint(NIGHT_TINT,0.01)
		await _bedtime()
	else:
		await _first_night()


# ------------------------------------------------------------ first night
const NIGHT_TINT := Color(0.58, 0.62, 0.95)
const DUSK_TINT := Color(1.0, 0.74, 0.58)

var _looked := {}


func _first_night() -> void:
	set_tint(DUSK_TINT, 0.01)
	await Director.begin()
	var g := marker("gate")
	await Director.walk_all([[player, [g, g + Vector2(300, -500), marker("door") + Vector2(90, 150)]], [buddy, [g + Vector2(-60, 40), g + Vector2(240, -460), marker("door") + Vector2(-90, 150)]]])
	player.face(buddy)
	buddy.face(player)
	await Director.say([
		"elara/excited: Here we are — home sweet tree! The kitchen's upstairs. I'll cook.",
		"knate/worried: Can I help?",
		"elara/annoyed: Have you ever cooked anything?",
		"knate/thinking: …I once watched the royal cooks boil an egg.",
		"elara/laugh: Let's look around first. Then you can help me upstairs.",
	])
	set_tint(NIGHT_TINT, 4.0)
	FX.ambient("fireflies", camera)
	await Director.end()
	Quests.start("first_night", "Home, for the First Time", "Explore the glade together before supper (3 things).", 3)
	for spot in [
		["door", marker("door") + Vector2(0, -20), "Look at the door"],
		["garden", Vector2(1250, 1700), "Look at the herbs"],
		["table", marker("table"), "Look at the table"],
		["elara", marker("table")+Vector2(220,0), "Ask about the chairs"],
		["pond", Vector2(900, 3350), "Look at the pond"],
		["sky", marker("gate") + Vector2(250, -150), "Look at the sky"],
	]:
		_inspect_spot(spot[0], spot[1], spot[2])
	var waited := 0.0
	while not Quests.is_done("first_night") and waited < 150.0:
		await get_tree().create_timer(0.5, false).timeout
		waited += 0.5
	# End the inspection phase before the sleep spots can compete for focus.
	while Director.busy:
		await get_tree().process_frame
	for spot in get_tree().get_nodes_in_group("first_night_inspections"):
		spot.set_enabled(false)
	Quests.complete("first_night")
	Game.set_flag("first_supper","cook")
	Game.goto_level("kitchen","start")


func _inspect_spot(id: String, pos: Vector2, prompt: String) -> void:
	var n := Node2D.new()
	n.position = Heartwood.snap(self, pos, 24.0)
	world.add_child(n)
	var it := Interactable.new()
	it.add_to_group("first_night_inspections")
	it.prompt = prompt
	it.prompt_height = 120.0
	it.radius = 160.0
	it.one_shot = true
	n.add_child(it)
	it.interacted.connect(func(_by: Node) -> void: _look(id))


const LOOK_LINES := {
	"door": [
		"narrator: A round door, grown right out of the living tree. Three names are carved above it.",
		"narrator: Two are old and worn soft by the rain. The third — ELARA — is fresh and bright.",
		"knate/thinking: …Just her name is new.",
	],
	"garden": [
		"narrator: Herbs in neat rows, each one labelled in careful handwriting.",
		"narrator: One label, older than the rest: 'GRAN'S. DO NOT PICK. (Yes, you, Elara.)'",
		"knate/laugh: Ha. She must have been something.",
	],
	"table": [
		"narrator: A round table with four chairs. Two of them have a fine layer of dust.",
		"knate/worried: Four chairs… and she lives alone?",
	],
	"pond": [
		"narrator: Fish shadows drift under the lily pads. In the water, a boy in a purple hoodie looks back.",
		"knate/worried: A prince with no kingdom and a book full of empty pages. …Hi.",
		"narrator: A frog plops into the pond and breaks the reflection. It feels like an answer.",
	],
	"sky": [
		"narrator: The stars here are different. Not one shape he knows.",
		"knate/worried: Grandpa… are you looking at these too? You said you'd come back.",
		"knate/thinking: …I'll be here. Somebody has to tell you where the good food is.",
	],
	"elara": [
		"elara/default: Hmm-hm-hmm… Oh! Hungry already? Two more minutes.",
		"knate/thinking: Elara… whose are the other chairs?",
		"elara/thinking: …Mum and Dad's. They went trading to the far markets three winters ago.",
		"elara/default: They haven't come back yet. [i]Yet.[/i] So I keep their chairs dusted. Mostly.",
		"knate/worried: I'm sorry.",
		"elara/happy: Don't be. Now there's someone to sit in one. Come on, we'll cook together.",
	],
}


func _look(id: String) -> void:
	if Director.busy:
		return
	if _looked.has(id):
		if id == "elara":
			await Director.say(["elara/annoyed: Two more minutes means two more minutes, Knate!"])
		return
	_looked[id] = true
	await Director.say(LOOK_LINES[id])
	Quests.progress("first_night")


func _bedtime() -> void:
	await Director.begin()
	await Director.say([
		"elara/bliss: Mmh… bed for me. Big day tomorrow.",
		"elara/default: There are spare blankets by the door. Find yourself somewhere cosy. Goodnight, Knate.",
		"knate/happy: Goodnight, Elara.",
	])
	await Director.walk(buddy, marker("door") + Vector2(0, 40))
	await buddy.create_tween().tween_property(buddy,"modulate:a",0.0,0.6).finished
	buddy.hide()
	await Director.end()
	Quests.start("sleep", "Somewhere to Sleep", "Find somewhere to sleep for the night.")
	var spots := [["the bench by the hedge", Vector2(3300, 1800)], ["the soft moss by the door", marker("door") + Vector2(-160, 80)], ["the chair at the table", marker("table") + Vector2(120, 40)]]
	var chosen := [""]
	for sp in spots:
		var n := Node2D.new()
		n.position = Heartwood.snap(self, sp[1], 24.0)
		world.add_child(n)
		var it := Interactable.new()
		it.prompt = "Sleep on " + str(sp[0])
		it.prompt_height = 110.0
		it.radius = 170.0
		n.add_child(it)
		it.interacted.connect(func(_by: Node) -> void:
			if chosen[0] == "":
				chosen[0] = sp[0])
	Game.set_objective(null)
	var waited := 0.0
	while chosen[0] == "" and waited < 120.0:
		await get_tree().create_timer(0.3, false).timeout
		waited += 0.3
	if chosen[0] == "":
		chosen[0] = "the soft moss by the door"
	Game.set_flag("first_bed", chosen[0])
	Quests.complete("sleep")
	await UI.fade_out(1.0)
	Audio.play_music("hearth", 1.0)
	await UI.narrate([
		"Knate curled up on " + str(chosen[0]) + ", under a roof of living leaves.",
		"For the first time since the night of the portal, he did not dream of it.",
	], 2.0)
	Game.set_flag("first_supper","")
	Life.start_calendar()
	Game.goto_level("home", "start", 0.05)


func _final_evening() -> void:
	await Director.begin()
	player.global_position = marker("cook")
	buddy.scripted = true
	buddy.velocity = Vector2.ZERO
	buddy.global_position = marker("knate_after")
	buddy.face(player)
	player.face(buddy)
	buddy.reset_trail()
	set_tint(Color(1.0, 0.72, 0.55), 0.01)
	camera.snap_to_target()
	Audio.play_music("hearth", 1.0)
	await _abduction()


func _abduction() -> void:
	Audio.play_music("", 2.0)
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
	# Return from the soldiers’ entrance to the two heroes before the attack.
	await Director.pan(player.global_position + Vector2(480, -100), 0.85, 1.0)
	await Director.say([
		"mortis: …The cook. My master hungers for her cooking.",
		"elara/shock: W-who are you?! Get out of my garden!",
		"mortis: Take her.",
		"knate/angry: ELARA! Get behind me!",
	])
	await Director.walk(buddy, player.global_position + Vector2(130, 30), 520.0)
	await Director.pan(player.global_position + Vector2(190, -95), 0.55, 1.3)
	# A skeleton swordsman lunges — Knate breaks its blade. This is the soul
	# the Grimoire binds: souls are earned, never given.
	var sw: Node2D = load("res://scenes/actors/dead_swordsman.tscn").instantiate()
	sw.set("lifetime", 0.0)
	sw.set("scripted", true)
	add_actor(sw, buddy.global_position + Vector2(162, -40))
	sw.modulate = Color(1, 1, 1, 0)
	FX.smoke(sw.global_position, Color(0.2, 0.6, 0.9, 0.8), 18)
	create_tween().tween_property(sw, "modulate:a", 1.0, 0.3)
	(sw as Actor).face(buddy)
	buddy.face(sw)
	await Director.wait(0.35)
	await Life.timing(self, ["Knate  /  Block"])
	(sw as Actor).play_anim("attack", true)
	await Director.wait(0.2)
	FX.hit_spark(buddy.global_position + Vector2(80,-85), Color("ffe6a0"))
	Audio.sfx("hit_heavy")
	Director.shake(0.2)
	await Life.timing(self, ["Knate  /  Break the blade"])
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
	t.tween_property(buddy, "global_position", buddy.global_position + Vector2(-305, 60), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(buddy.sprite, "rotation", deg_to_rad(-85), 0.35)
	await t.finished
	FX.dust(buddy.global_position, Color(0.5, 0.5, 0.6, 0.7), 14)
	await Director.say([
		"elara/cry: KNATE!",
		"mortis: The boy is nothing. Bring the girl to my master in the Dead Lands.",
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
		"thorn: And the only road there runs south from the market, through Castle Thornhold — the Forest King's castle. Draegon serves Mortis now.",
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
	var gained := Game.add_item("water", 2)
	Audio.sfx("pickup")
	UI.toast("Got %d× Sweet Fresh Water (%d/%d flasks) — press " % [gained, Game.item_count("water"), Game.flask_slots()] + UI.key_label("drink") + " to drink and restore 3 hearts.", ThemeBuilder.LEAF)
	await Director.end()
	Game.set_flag("abducted")
	Game.set_flag("has_sword")
	set_exit("East", true)
	Quests.start("rescue", "Rescue Elara", "Follow the eastern road to Willowmere Market. Take its south exit toward the castle.")
	Audio.play_music("journey", 2.0)
	await UI.chapter_card("Beyond the glade" if Game.story_mode() else "Chapter II", "The Grimoire Awakens", 2.0)
	Game.save_game()


func breakfast(story := false, beside := false) -> void:
	var dish := "honey_pancakes"
	if not story:
		if not Life.free_time() or int(Game.flag("farm_minutes",420)) >= 720:
			UI.toast("Breakfast is over. Dinner is upstairs in the kitchen.")
			return
		if int(Game.flag("breakfast_day",0)) == Life.day(): return
		var options := []
		var foods := []
		for item in ["honey_pancakes","honey_bread","fruit_salad","porridge"]:
			if Game.item_count(item)+HomeLife.stored(item)>0:
				options.append(Items.name_of(item))
				foods.append(item)
		if foods.is_empty():
			UI.toast("Prepare pancakes, cinnamon rice or fruit salad upstairs, or buy honey bread.")
			return
		options.append("Later")
		var chosen := await Director.say([options])
		if chosen < 0 or chosen >= foods.size(): return
		dish = foods[chosen]
		if Game.item_count(dish)>0:
			Game.remove_item(dish)
		else:
			Game.set_flag("pantry_"+dish,HomeLife.stored(dish)-1)
		await Director.begin(false)
		beside = bool(Game.flag("sat_together"))
	Game.set_flag("breakfast_day",Life.day())
	get_tree().call_group("breakfast","set_enabled",false)
	buddy.scripted = true
	buddy.velocity = Vector2.ZERO
	var table := marker("table")
	await UI.fade_out(0.25)
	UI.hud_visible(false)
	var plates := preload("res://src/world/seated_pair.gd").place(self,
		Vector2(2712,1480) if beside else Vector2(2502,1630),Vector2(2922,1644),0 if beside else 1,-1)
	var top := $World/Prop3.duplicate() as Sprite2D
	plates.add_child(top)
	# The back seat sits behind the tabletop. Side seats overlap its rim.
	plates.move_child(top,0)
	if beside: plates.move_child(plates.get_node("Knate"),0)
	for offset in [Vector2(92,-67),Vector2(-12,-128) if beside else Vector2(-108,-83)]:
		var plate := Sprite2D.new()
		plate.texture = Items.icon(dish)
		plate.scale = Vector2.ONE*76/plate.texture.get_width()
		plate.position = table+offset
		plates.add_child(plate)
	camera.follow = false
	camera.global_position = table-Vector2(0,115)
	camera.zoom = Vector2.ONE*1.45
	await UI.fade_in(0.3)
	await plates.call("eat")
	if story: return
	player.heal(Items.heal(dish))
	buddy.heal(Items.heal(dish))
	Game.set_flag("closeness",int(Game.flag("closeness",0))+1)
	await Director.say(["elara/happy: I saved you the bigger half.","knate/grin: You say that every morning."])
	await UI.fade_out(0.25)
	plates.queue_free()
	buddy.scripted = false
	camera.zoom = Vector2.ONE*camera_zoom
	camera.follow = true
	camera.snap_to_target()
	await UI.fade_in(0.25)
	UI.hud_visible(true)
	await Director.end()
	Game.save_game()
