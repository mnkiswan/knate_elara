extends "res://src/levels/snow_realm.gd"

const Campaign = preload("res://src/levels/snow_campaign_layout.gd")
const SledRunGame = preload("res://src/ui/sled_run.gd")
const CRYPT_SEALS := [["shield", "Shield"], ["bow", "Bow"], ["lantern", "Lantern"]]

var _exit_gate: CollisionShape2D
var _gate_art: Sprite2D
var _ritual_step := 0
var _boss_started := false
var _track_foes := false
var _runa_statue: Sprite2D
var _warmth: Node2D
const WarmthMeter = preload("res://src/world/warmth.gd")
var _granary: Actor
var _raid_wave := 0
var _raid_running := false
var _isolde_volleys := 0
var _volleys_with_runa := 0
var _frost_timer: Timer
const RAID_WAVES := [
	[["11", "Collector", 0, 10], ["11", "Collector", 1, 10], ["11", "Collector", 2, 10]],
	[["11", "Collector", 0, 10], ["11", "Collector", 0, 10], ["11", "Collector", 1, 10], ["11", "Collector", 2, 10]],
	[["07", "Collector Captain", 1, 18], ["11", "Collector", 0, 10], ["11", "Collector", 2, 10]],
]


func _ready() -> void:
	_ground = $Ground
	_walls = $Walls
	markers = $Markers
	$LayoutPoints.hide()
	if Game.current_level_id.is_empty():
		Game.room_preview = true
		Game.current_level_id = level_id
		Game.set_flag("snow_redesign")
		Game.set_flag("grimoire_awakened")
	for footprint in find_children("Footprint", "StaticBody2D", true, false):
		for collider in footprint.get_children():
			if collider is CollisionShape2D and collider.shape is RectangleShape2D:
				var relative: Transform2D = _walls.global_transform.affine_inverse() * collider.global_transform
				var size: Vector2 = collider.shape.size * relative.get_scale().abs()
				var wall := _solid(Rect2(relative.origin - size * 0.5, size))
				wall.rotation = relative.get_rotation()
				wall.disabled = collider.disabled
				if collider.name == "CryptBarrier":
					_exit_gate = wall
		footprint.collision_layer = 0
	_enter_level()


func _point(key: String) -> Array:
	var local := to_local((get_node("%" + key) as Node2D).global_position) / bounds.size
	return [local.x, local.y]


func _travel_point(id: String, target: String, key: String, spawn: String, enabled: bool) -> void:
	_interact(id, Game.door_prompt(level_id, id, target, spawn), _point(key),
		func() -> void: Game.use_door(level_id, id, target, spawn), enabled)


func _setup() -> void:
	if not Quests.is_active(QUEST) and not Quests.is_done(QUEST):
		Quests.start(QUEST, "Find Elara", "Search the wreck at the river. Elara left a trail.")
	var ids := Campaign.SITES.keys()
	var index := ids.find(level_id)
	if index > 0 and level_id != "snow_assault":
		_travel_point("back", ids[index - 1], "BackExit", "return", true)
	if index < ids.size() - 1:
		_travel_point("forward", ids[index + 1], "ForwardExit", "start", _done())
		if _done():
			_guide("forward")
	match level_id:
		"snow_valley": _valley()
		"snow_mountain": _mountain()
		"snow_colony": _colony()
		"snow_longhouse": _longhouse()
		"snow_ruins": _ruins()
		"snow_flats": _flats()
		"snow_rebel_gate": _town_gate()
		"snow_rebel_town": _rebel_town()
		"snow_assembly": _assembly()
		"snow_memorial": _memorial()
		"snow_crypt": _crypt()
		"snow_last_post": _last_post()
		"snow_defences": _defences()
		"snow_castle_front": _castle_front()
		"snow_service": _service()
		"snow_basement": _basement()
		"snow_supply_vault": _supply_vault()
		"snow_throne_room": _throne_room()
		"snow_assault": _assault()


func _start() -> void:
	if not Game.flag("seen_" + level_id):
		Game.set_flag("seen_" + level_id)
		UI.banner(Game.LEVEL_NAMES[level_id], "Frostveil Peaks")


func _done() -> bool:
	return bool(Game.flag("campaign_" + Campaign.SITES[level_id]))


func _goal(text: String, marker_id := "") -> void:
	_track_foes = false
	Quests.set_text(QUEST, text)
	_guide(marker_id)


func _complete(text: String) -> void:
	Game.set_flag("campaign_" + Campaign.SITES[level_id])
	if _guides.has("forward"):
		_set_enabled("forward", true)
		_goal(text, "forward")
	else:
		_goal(text)
	Game.save_game()


func _battle(entries: Array, next_goal: String) -> void:
	_track_foes = true
	_encounter("campaign_" + Campaign.SITES[level_id], entries,
		func() -> void: _complete(next_goal))


func _physics_process(delta: float) -> void:
	if _track_foes and (not is_instance_valid(_guide_target) or (_guide_target is Enemy and _guide_target.dead)):
		_guide_node(Combat.nearest_enemy_of(player))
	super._physics_process(delta)


func _valley() -> void:
	if not _done():
		_mission_object("ribbon", "Free Elara’s blossom from the ice", _point("Ribbon"), _valley_clue)
		var ribbon := Line2D.new()
		ribbon.position = _p(_point("Ribbon"))
		ribbon.width = 8.0
		ribbon.default_color = Color("#f2a7c8")
		ribbon.points = PackedVector2Array([Vector2(-15, 2), Vector2(1, -6), Vector2(12, -2),
			Vector2(4, 9), Vector2(21, 12)])
		_ground.add_child(ribbon)
		(_guides["ribbon"] as Interactable).interacted.connect(func(_actor: Node) -> void: ribbon.hide())
		_goal("Something pink glints in the ice by the wreck. Elara’s trail?", "ribbon")


func _valley_clue() -> void:
	if not Game.flag("knate_joined"):
		# Started from the title: a short recap of Episode I.
		await Director.say([
			"narrator: Knate was a prince who fell out of his own world into the Heartwood, with a sword and a book of empty pages.",
			"narrator: Elara of the Tree-Folk took him in. Then Mortis, king of the dead, sent his soldiers to take her. She is the finest cook in any realm.",
			"narrator: Knate followed her trail of pink blossoms through Castle Thornhold and up into the Frostveil Peaks.",
		])
	await Director.say([
		"narrator: A small pink blossom is frozen in clear ice beneath the hanging clothes — still in flower.",
		"knate: Another one. She’s been dropping them since Thornhold. She picks them off her own shoulders so I can follow.",
		"narrator: The clothes on the black branches belong to the dead. Here, people hang what their loved ones wore, so the wind still knows their names.",
		"narrator: Convoy tracks that never melt cross the river and climb the pass.",
	])
	if Game.flag("bound_dead_spearman") or Game.flag("bound_dead_archer"):
		# Episode II uses its own set of souls; say why the castle pages fall silent.
		await Director.say([
			"narrator: The Grimoire lies cold in Knate's bag. The castle pages have frosted over. Only the Swordsman from Elara's garden still answers.",
			"knate: The others are sleeping through this cold. Up here I'll have to earn new friends.",
		])
	_set_enabled("ribbon", false)
	_complete("Follow Elara’s tracks into the mountains.")


func _mountain() -> void:
	if not _done():
		_goal("The Queen’s watch shoots anyone on the road, her own people included. Use the boulders for cover and close in on the archers.")
		_battle([["07", "Snow Watch Patrol", _point("SnowWatchPatrol"), 9], ["bowman", "Snow Watch Archer", _point("SnowWatchArcher"), 8],
			["bowman", "High Pass Archer", _point("HighPassArcher"), 8]], "The road is clear. Follow the tracks to the workers’ colony.")


func _colony() -> void:
	# The small timber landings are painted into the cliff. Seat the shelters on them.
	if _done():
		_npc("19", "Displaced Farmhand", _point("DisplacedFarmhand"), "Try the longhouse up the road. Nessa has the key and a pot on the stove.")
	else:
		_goal("The workers don’t seem to feel your blows. Hold them off until they stand down.")
		_battle([["19-furious", "Displaced Farmhand", _point("DisplacedFarmhand2"), 5],
			["20-furious", "Colony Elder", _point("ColonyElder"), 5],
			["21-furious", "Nessa, the Forager", _point("NessaTheForager"), 5]], "The workers stand down. Follow their road to the communal longhouse.")


func _longhouse() -> void:
	# The painted bed, stove and dining table define distinct spaces in the shelter.
	_npc("20", "Colony Elder", _point("ColonyElder"), "Keep the fire going, Nessa. There are eight of us to get through the night.")
	_npc("21", "Nessa", _point("Nessa"), "", _ask_nessa)
	if not Game.flag("colonists_spared"):
		_npc("19", "Nessa’s Son", _point("NessasSon"), "", _share_flask, 120.0)
	if not _done():
		_goal("Speak to Nessa in the longhouse. She knows who saw Elara.", "Nessa")


func _ask_nessa() -> void:
	if _done():
		await Director.say(["nessa: Take the road past the ruined settlement. Frostia will listen if you bring her proof."])
		return
	await Director.say([
		"nessa: We thought you were with the soldiers. They pulled the beams out of our shelters when we hid the grain.",
		"nessa: When the harvest failed, the Queen gave the hungriest of us her fruit. Eat it and you feel no pain, and you never starve.",
		"nessa: You also never stop being hungry. That’s why we fight like animals. That’s why we didn’t fall when you hit us.",
		"knate: She made you like this… so you’d need her.",
		"knate: The girl I’m looking for crossed the river last night. Did she pass here?",
		"nessa: I saw her with Mortis. She dropped something by the wrecks. Tell Frostia what you find. Her scouts followed them toward the castle.",
	])
	_complete("Search the destroyed settlement for what Elara left behind.")


## Optional mercy: share Elara’s Sweet Fresh Water with a sick child. Sets
## `colonists_spared`, and Nessa’s workers come to defend the town at the end.
func _share_flask() -> void:
	if Game.flag("colonists_spared"):
		return
	var flask := Game.item_count("water") > 0
	await Director.say([
		"narrator: Nessa’s son is burning with fever. He never ate the Queen’s fruit. His mother wouldn’t let him.",
		"knate: Here. Elara made this. One sip." if flask else "knate: Here. It’s the last of my travel bread. Eat it slowly.",
		"narrator: The colour comes back to his cheeks. Behind you, the whole longhouse has gone quiet.",
		"nessa: …You gave that to one of ours, after we tried to kill you.",
		"nessa: If the Queen’s soldiers come for the rebels, they won’t fight alone. You have my word.",
	])
	if flask:
		Game.remove_item("water")
	Game.set_flag("colonists_spared")
	var boy: NPC = _actors.get("Nessa’s Son")
	if is_instance_valid(boy):
		boy.interact.set_enabled(false)
	Game.save_game()


func _ruins() -> void:
	_npc("05", "Ruins Survivor", _point("RuinsSurvivor"), "Elara slipped the writ from the captain’s satchel. I hid it beneath the sill of the last house.")
	if not _done():
		_mission_object("writ", "Search the broken door sill", _point("Writ"), _recover_writ)
		_goal("Look for Elara’s clue at the last ruined doorway.", "writ")


func _recover_writ() -> void:
	await Director.say([
		"narrator: The writ lists seized grain, a boat requisitioned for Mortis, and a column of names. Cooks. Every cook in the Frostveil, ‘delivered’.",
		"narrator: The last name on the list is in fresh ink: Elara of Willowmere.",
		"knate: That’s what Mortis wants. Good food gives the dead their strength. He’s feeding his army, and Isolde is paying him in cooks.",
		"knate: Elara stole this from their captain. She wanted someone to know.",
	])
	Game.add_item("frostveil_writ")
	_set_enabled("writ", false)
	_complete("Bring Elara’s evidence to Frostia. The rebel town is past the flats.")


func _flats() -> void:
	# Leave the flats exposed after the tight quarters of the wrecked settlement.
	if not _done():
		_start_blizzard([_point("Brazier"), _point("Brazier2"), _point("Brazier3")])
		_goal("Clear the watch from the flats. The rebel gate lies beyond the river.")
		_battle([["07", "Royal Roadblock", _point("RoyalRoadblock"), 11], ["11", "Watch Outrider", _point("WatchOutrider"), 9]],
			"Reach the rebel gate and show them the writ.")


func _town_gate() -> void:
	_gate_art = $World/Gate
	if _done():
		_gate_art.texture = _castle_texture("gate_open")
	_npc("04", "Rebel Gatekeeper", _point("RebelGatekeeper"), "", _show_writ)
	if not _done():
		_goal("Talk to the gatekeeper. Show her the order Elara left.", "Rebel Gatekeeper")


func _show_writ() -> void:
	if _done():
		await Director.say(["gatekeeper: Follow the bell to the square. Frostia is hearing from the scouts."])
		return
	if Game.item_count("frostveil_writ") == 0:
		await Director.say(["gatekeeper: Bring me proof this came from the Queen’s watch."])
		return
	await Director.say([
		"gatekeeper: That seal was on the order that emptied our food stores. I’ll let you through with our escort.",
		"knate: I need to find the girl they put on that boat.",
		"gatekeeper: Speak to Icetusk. His boat’s the one on the writ.",
	])
	_gate_art.texture = _castle_texture("gate_open")
	_complete("Find Icetusk among the workshops in the rebel town.")


func _rebel_town() -> void:
	_npc("14", "Rebel Blacksmith", _point("RebelBlacksmith"), "The watch seized our good tools. I’m making hinges from broken plough blades.", Callable(), 155.0, _point("BlacksmithWorkstation"))
	_npc("10", "Rebel Medic", _point("RebelMedic"), "We have one clean bandage left. Frostia is asking the assembly to bring the medicine home.", Callable(), 155.0, _point("MedicWorkstation"))
	_npc("05", "Town Resident", _point("TownResident"), "I put the last bread aside for the gate watch. They’ve been out there since dusk.")
	_npc("03", "Icetusk", _point("Icetusk"), "", _ask_boatman)
	if not _done() and Game.flag("campaign_icetusk_met"):
		_night_raid.call_deferred()
	elif not _done():
		_goal("Find Icetusk. Ask what happened to his boat and where Mortis took Elara.", "Icetusk")


func _ask_boatman() -> void:
	if _raid_running:
		return
	if _done():
		await Director.say(["icetusk: Frostia knows the scout who watched the loading. Go to the square."])
		return
	await Director.say([
		"icetusk: Mortis took Elara aboard my boat. I couldn’t stop him. Frostia sent a scout after them, but the castle watch took her.",
		"icetusk: My father’s name is on that writ too. Bram. He cooked for this whole town. They took him on the same convoy.",
		"knate: Then we want the same thing. First, we get the scout out.",
		"icetusk: The assembly is deciding whether to risk the raid. Bring the writ. They need to see why we can’t wait.",
		"icetusk: But not tonight. You can barely stand. There’s a bed at my place, and a bowl of something hot.",
	])
	Game.set_flag("campaign_icetusk_met")
	Game.save_game()
	await UI.fade_out(0.8)
	await UI.narrate(["A thin soup. A narrow bed. For a few hours, Knate sleeps.",
		"Then the bell."], 1.8)
	_night_raid()


# ------------------------------------------------------------- night raid
## The Queen's Collectors come for the granary at night. Rebel archers hold
## the watchtowers, Knate holds the street. If the granary falls, the raid
## starts again (nothing is lost).
func _night_raid() -> void:
	if _raid_running:
		return
	_raid_running = true
	set_tint(Color("#5d6a9c"), 0.01)
	UI.fade_in(0.6)
	if not is_instance_valid(_granary):
		var props: Texture2D = load(FOLDER + "castle/props.png")
		var k := props.get_size() / Vector2(3583, 2846)
		var e: Array = Layouts.ATLAS["cask"]
		var art := AtlasTexture.new()
		art.atlas = props
		art.filter_clip = true
		art.region = Rect2(Vector2(e[0], e[1]) * k, Vector2(e[2], e[3]) * k)
		_granary = preload("res://src/actors/snow_granary.gd").new()
		_granary.set("art", art)
		_granary.display_name = "The Granary"
		_granary.max_hp = 30
		_granary.body_height = 170.0
		_granary.hurt_radius = 95.0
		add_actor(_granary, _p(_point("Granary")))
		_granary.died.connect(func(_a: Actor) -> void: _raid_lost())
		for tower in ["WestTower", "EastTower"]:
			var spot := _point(tower)
			var archer: Node2D = preload("res://src/actors/snow_tower_archer.gd").new()
			archer.set("sheet", load(FOLDER + "characters/05.png"))
			add_actor(archer, _p(spot))
	player.global_position = _p(_point("Granary")) + Vector2(0, 160)
	camera.snap_to_target()
	Audio.play_music("boss", 0.6)
	await Director.begin()
	await Director.say([
		"narrator: The town bell is ringing. Torches move between the houses.",
		"icetusk: Collectors! They’re going for the granary. That’s the whole winter in there!",
		"icetusk: Our archers have the towers. Keep them off the grain!",
	])
	await Director.end()
	UI.show_boss_bar(_granary)
	_raid_wave = 0
	_next_wave()


func _next_wave() -> void:
	if _raid_wave >= RAID_WAVES.size():
		_raid_won()
		return
	var wave: Array = RAID_WAVES[_raid_wave]
	_raid_wave += 1
	UI.toast("Wave %d of %d" % [_raid_wave, RAID_WAVES.size()], Color("#f2d38c"))
	_goal("Night raid: protect the granary (wave %d of %d)." % [_raid_wave, RAID_WAVES.size()])
	_track_foes = true
	var remaining := [wave.size()]
	for foe in wave:
		var spot: Array = _point(["WestRaidSpawn", "EastRaidSpawn", "SouthRaidSpawn"][foe[2]])
		var raider := _enemy(foe[0], foe[1], spot, foe[3], func() -> void:
			remaining[0] -= 1
			if remaining[0] == 0 and _raid_running:
				_next_wave.call_deferred())
		raider.aggro_range = 4000.0
		FX.smoke(raider.global_position, Color(0.3, 0.35, 0.5, 0.8), 16)


func _raid_lost() -> void:
	if not _raid_running:
		return
	_raid_running = false
	_track_foes = false
	UI.hide_boss_bar()
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.dead:
			e.queue_free()
	await Director.begin()
	await Director.say([
		"narrator: Smoke pours from the granary. The Collectors drag sacks into the dark.",
		"knate: No… not like this. Again — I can stop them!",
	])
	await Director.end()
	_granary.queue_free()
	_granary = null
	await UI.fade_out(0.5)
	_night_raid()


func _raid_won() -> void:
	_raid_running = false
	_track_foes = false
	UI.hide_boss_bar()
	Audio.play_music("snow_town", 1.0)
	await Director.begin()
	await Director.say([
		"narrator: The last Collector runs for the trees. The granary still stands.",
		"frostia: …You. The boy with the grave-book.",
		"frostia: You fought for a town that isn’t yours, for grain you’ll never eat.",
		"knate: Someone fought for me once. In a forest a long way from here.",
		"frostia: Hm. Come to the square at first light. Bring the writ. We’ll talk.",
	])
	await Director.end()
	set_tint(Color(1, 1, 1), 2.0)
	Game.set_flag("campaign_night_raid")
	_complete("Take the writ to Frostia and the town assembly.")


func _assembly() -> void:
	_npc("05", "Assembly Elder", _point("AssemblyElder"), "If we go, we take what was seized and leave the rest.")
	_npc("09", "Mill Worker", _point("MillWorker"), "My cart can take fuel and the sacks. Leave enough room for the injured.")
	_npc("02", "Frostia", _point("Frostia"), "", _agree_raid)
	if not _done():
		_goal("Bring Elara’s writ to Frostia on the wooden stage.", "Frostia")


func _agree_raid() -> void:
	if _done():
		await Director.say(["frostia: Find Elsin at the old watch post. She knew the castle before Isolde shut it."])
		return
	await Director.begin()
	await Director.pan(_p(_point("Frostia")), 0.55)
	await Director.say([
		"frostia: That book in your bag. You raise the dead with it. Here we hang our dead in the trees so they can rest.",
		"knate: The Grimoire only keeps souls that choose to come with me. I don’t dig anyone up.",
		"frostia: …Then prove it. The writ names our grain, our medicine, and Icetusk’s boat. They keep all of it under the service hall.",
		"frostia: The castle has seed grain too. With seed I can cook the old way, food that can wake the workers from the Queen’s fruit.",
		"frostia: …My sister Runa was the Queen’s shield captain. She refused to hand over the cooks. She went into that castle two winters ago and never came out.",
		"knate: Your scout can tell me where Mortis landed. I’ll go for her and open the loading door for your carts.",
		"frostia: Find Elsin first. Our old watch captain died guarding this road. Her bow can reach the castle’s outer locks.",
	])
	await Director.end()
	_complete("Find Captain Elsin’s memorial. Her unit left instructions for opening her post.")


func _memorial() -> void:
	_npc("04", "Retired Watchkeeper", _point("RetiredWatchkeeper"),
		"Elsin kept the road open for our carts. The unit carved its watch order into the memorial.")
	if not _done():
		_mission_object("inscription", "Read the watch memorial", _point("Inscription"), _read_memorial)
		_goal("Examine the memorial. Bring its three marks to Elsin’s crypt.", "inscription")


func _read_memorial() -> void:
	await Director.say([
		"narrator: ‘When Captain Elsin called the watch, we raised the shield first, took up the bow second, and lit the lantern to guide everyone home.’",
		"knate: Shield, bow, lantern. I’ll look for those marks in the crypt.",
	])
	_set_enabled("inscription", false)
	_complete("Enter the crypt. The watch order was Shield, Bow, Lantern.")


func _crypt() -> void:
	_gate_art = $World/Gate
	if _done():
		_gate_art.texture = _castle_texture("gate_open")
		_exit_gate.disabled = true
		return
	_ritual_step = clampi(int(Game.flag("campaign_crypt_step", 0)), 0, 2)
	_interact("notes", "Review the memorial marks", _point("Notes"), _review_crypt)
	for seal in CRYPT_SEALS:
		var key: String = seal[0]
		var pos := _point(seal[1])
		_puzzle_labels[key] = _puzzle_label(seal[1], _p(pos) + Vector2(0, 49))
		_interact(key, "Set the " + seal[1] + " seal", pos, _crypt_seal.bind(key))
	_mark_crypt()


func _review_crypt() -> void:
	await Director.say(["narrator: The memorial reads Shield, Bow, Lantern. Seals already set have a green check."])
	_guide(Campaign.PRISON_PUZZLE[_ritual_step])


func _mark_crypt() -> void:
	for i in CRYPT_SEALS.size():
		var label: Label = _puzzle_labels[CRYPT_SEALS[i][0]]
		label.text = CRYPT_SEALS[i][1] + (" ✓" if i < _ritual_step else "")
		label.modulate = Color("#a6e9c3") if i < _ritual_step else Color.WHITE
	_goal("Set the crypt seals in the watch order (%d / 3). Review the notes by the stairs for a hint." % _ritual_step,
		Campaign.PRISON_PUZZLE[_ritual_step] if _ritual_step < 3 else "")


func _crypt_seal(key: String) -> void:
	if _done():
		return
	var spot: Interactable = _guides[key]
	if key != Campaign.PRISON_PUZZLE[_ritual_step]:
		FX.ring(spot.position, 95, Color("#e78c76"), .45)
		UI.toast("That seal doesn’t answer yet. The notes by the stairs have the order.")
		return
	_ritual_step += 1
	Game.set_flag("campaign_crypt_step", _ritual_step)
	FX.ring(spot.position, 95, Color("#aee9c6"), .55)
	_mark_crypt()
	if _ritual_step < 3:
		Game.save_game()
		return
	for seal in CRYPT_SEALS:
		_set_enabled(seal[0], false)
	_set_enabled("notes", false)
	_gate_art.texture = _castle_texture("gate_open")
	_exit_gate.set_deferred("disabled", true)
	_path_guide.invalidate()
	_complete("The crypt is open. Find Captain Elsin at her last post.")


func _last_post() -> void:
	var bound := bool(Game.flag("snow_archer_bound"))
	if not bound:
		_npc("06", "Captain Elsin", _point("CaptainElsin"), "", _bind_elsin)
	if _done():
		return
	_show_archer_target("Cairn lantern", _point("CairnLantern"))
	_interact("elsin_post", "Signal Elsin at the cairn lantern", _point("ElsinPost"),
		_signal_archer.bind(_point("ElsinPost"), _point("CairnLantern"), _light_cairn), bound)
	_goal("Face the blue lantern and signal Elsin." if bound else "Speak to Captain Elsin’s spirit.",
		"elsin_post" if bound else "Captain Elsin")


func _bind_elsin() -> void:
	await Director.say([
		"elsin: I was the west-road captain. Isolde ordered me to burn the settlers’ winter stores. I turned my bow on her patrol instead.",
		"knate: Frostia sent me. The watch has her scout. Can you help me reach the castle?",
		"elsin: You carry a grave-book. It cannot keep a soul that has not chosen its keeper.",
		"elsin: So. Draw your sword, boy. Beat me, and my bow is yours.",
	])
	Game.set_flag("campaign_elsin_trial")
	var spirit: NPC = _actors["Captain Elsin"]
	var where := spirit.position / bounds.size
	spirit.queue_free()
	var duel := _enemy("bowman", "Captain Elsin’s Spirit", [where.x, where.y], 12, _elsin_falls)
	duel.modulate = Color(0.7, 0.85, 1.25, 0.9)
	_track_foes = true
	_guide_node(duel)
	_goal("Captain Elsin is testing you. Defeat her spirit.")


func _elsin_falls() -> void:
	_track_foes = false
	await Director.say([
		"elsin: …Good. You fight like someone with something to lose.",
		"elsin: Take my bow into your book. At the marker, face the blue lantern and signal. I’ll be there when you need a shot.",
		"narrator: Ink spreads across a new page of the Grimoire: a woman with a long bow, standing watch.",
	])
	Game.set_flag("snow_archer_bound")
	Game.set_flag("snow_grimoire_elsin")
	Game.set_flag("snow_summon", "dead_archer")
	Game.set_flag("grimoire_awakened")
	Game.add_necro(65)
	_set_enabled("elsin_post", true)
	_goal("Face the blue lantern and interact at the marker to signal Elsin. Puzzle shots cost no energy.", "elsin_post")
	Game.save_game()


func _light_cairn() -> void:
	_set_enabled("elsin_post", false)
	$World/LitLantern.show()
	_complete("Elsin has opened the road. Approach the castle through the outer defenses.")


func _defences() -> void:
	if not _done():
		_goal("Fight through the outer watch. Use rocks as cover from the archers.")
		_battle([["bowman", "Outer Watch Archer", _point("OuterWatchArcher"), 9], ["07", "Watch Shield Guard", _point("WatchShieldGuard"), 14],
			["bowman", "East Bank Archer", _point("EastBankArcher"), 9]], "Take the open road to Snow Castle’s front gate.")


func _castle_front() -> void:
	if _done():
		return
	_interact("service_way", "Follow the scout’s covered service stairs", _point("ServiceWay"), _use_service_way)
	_goal("Defeat the front patrol, or go around its right flank to the covered service stairs.", "service_way")
	_battle([["07", "Gate Captain", _point("GateCaptain"), 19], ["bowman", "Gate Archer", _point("GateArcher"), 11]],
		"The gate patrol is down. Enter the service hall.")


func _use_service_way() -> void:
	await Director.say(["elsin: The scout marked these stairs from the inside. They come up behind the front watch."])
	Game.set_flag("campaign_covered_approach")
	_complete("The covered route is open. Enter the service hall.")
	Game.use_door(level_id, "service_way", "snow_service")


func _service() -> void:
	_gate_art = $World/Gate
	if _done():
		_gate_art.texture = _castle_texture("gate_open")
		return
	if Game.flag("campaign_scout_free"):
		_frozen_runa()
		return
	_npc("10", "Detained Scout", _point("DetainedScout"), "I saw the boat’s destination written on their papers. Find the key and I’ll show you.")
	var cleared := bool(Game.flag("campaign_service_watch_clear"))
	_interact("free_scout", "Unlock the scout’s cell", _point("FreeScout"), _free_scout, cleared)
	if cleared:
		_goal("Unlock the scout’s cell in the east wing.", "free_scout")
	else:
		_goal("The watch has the scout’s cell key. Clear the service hall.")
		var enemies := [["07", "Service Jailer", _point("ServiceJailer"), 16]]
		if not Game.flag("campaign_covered_approach"):
			enemies.append(["bowman", "Service Sentry", _point("ServiceSentry"), 9])
		_encounter("campaign_service_watch_clear", enemies, func() -> void:
			_set_enabled("free_scout", true)
			_goal("Unlock the scout’s cell.", "free_scout"))


func _free_scout() -> void:
	await Director.say([
		"scout: Mortis took Elara to the far quay. His landing order said to watch for a lantern over the water.",
		"knate: Get that to Icetusk. Tell Frostia to bring her carts to the loading door. I’ll open it from below.",
	])
	_set_enabled("free_scout", false)
	_gate_art.texture = _castle_texture("gate_open")
	await Director.say([
		"scout: One more thing. At the back of the hall there’s a woman frozen standing up, shield raised. The guards won’t go near her.",
		"knate: Frostia’s sister. Runa.",
	])
	(_actors["Detained Scout"] as NPC).queue_free()
	Game.set_flag("campaign_scout_free")
	Game.save_game()
	_frozen_runa()


## Captain Runa, frozen for refusing Isolde. Her spirit duels Knate (souls are
## earned, never given), then joins the Grimoire as the Dead Shieldmaiden.
func _frozen_runa() -> void:
	if Game.flag("snow_shield_bound"):
		_complete("Open the basement mechanisms and clear a way for Frostia’s carts.")
		return
	_runa_statue = $World/RunaStatue
	_runa_statue.show()
	_runa_statue.modulate = Color(0.62, 0.84, 1.15, 0.92)
	FX.soul(_p(_point("FrozenRuna")) + Vector2(0, -60), Color(0.6, 0.85, 1.0, 0.6))
	_interact("runa", "Touch the frozen captain", _point("FrozenRuna"), _wake_runa)
	_goal("A captain stands frozen at the back of the hall. Find Runa.", "runa")


func _wake_runa() -> void:
	_set_enabled("runa", false)
	if is_instance_valid(_runa_statue):
		FX.smoke(_runa_statue.global_position, Color(0.7, 0.9, 1.0, 0.9), 26, 1.1)
		Audio.sfx("metal_break", -4.0)
		_runa_statue.hide()
	await Director.say([
		"narrator: The ice around the captain cracks. A pale light steps out of it, still holding the shield.",
		"runa: Another of Isolde’s errand boys? Come to see the traitor who would not kneel?",
		"knate: Frostia sent me. Your sister. She never stopped looking for you.",
		"runa: …Frostia. Then she is alive. And you carry a grave-book.",
		"runa: A shield goes only to someone who can get past it. Show me.",
	])
	var duel := _enemy("07", "Captain Runa’s Spirit", _point("FrozenRuna"), 16, _runa_falls)
	duel.modulate = Color(0.7, 0.88, 1.25, 0.9)
	_track_foes = true
	_guide_node(duel)
	_goal("Runa is testing you. Get past her shield.")


func _runa_falls() -> void:
	_track_foes = false
	await Director.say([
		"runa: …Ha. You don’t give up. Neither did I.",
		"runa: Take my shield into your book, Knate. Tell my sister I never knelt.",
		"narrator: A new page fills with ink: a tall woman behind a tower shield, standing guard.",
	])
	Game.set_flag("snow_shield_bound")
	Game.set_flag("snow_summon", "dead_shieldmaiden")
	Game.add_necro(50)
	UI.toast("New soul: Dead Shieldmaiden. " + ("Press RT to choose her" if UI.using_gamepad else "Press 3 to choose her") + ", then summon. Stand close behind her shield.", Color("#bfe3ff"))
	_complete("Open the basement mechanisms and clear a way for Frostia’s carts. Runa’s shield can turn the frost traps.")


func _basement() -> void:
	var pin_removed := bool(Game.flag("campaign_basement_pin"))
	_gate_art = $World/Gate
	if _done():
		_gate_art.texture = _castle_texture("gate_open")
		return
	_show_archer_target("Winch pin", _point("WinchPin"))
	_archer_target_label.visible = not pin_removed
	_archer_target_glow.visible = not pin_removed
	_interact("pin", "Signal Elsin at the blue winch pin", _point("ArcheryPost"),
		_signal_archer.bind(_point("ArcheryPost"), _point("WinchPin"), _basement_pin_shot), not pin_removed)
	_interact("winch", "Raise the loading grille", _point("Winch"), _turn_winch, pin_removed)
	_basement_goal(pin_removed)
	var pulses := Timer.new()
	pulses.wait_time = 3.6
	pulses.autostart = true
	pulses.timeout.connect(_basement_pulse)
	add_child(pulses)


func _basement_goal(pin_removed: bool) -> void:
	if pin_removed:
		_goal("The pin is free. Avoid the frost traps and turn the winch on the far side.", "winch")
	else:
		_goal("Frost circles cover the floor. Summon Runa (3) and keep behind her shield, then signal Elsin at the blue winch pin.", "pin")


func _basement_pin_shot() -> void:
	Game.set_flag("campaign_basement_pin")
	_set_enabled("pin", false)
	_set_enabled("winch", true)
	_basement_goal(true)
	Game.save_game()


func _basement_pulse() -> void:
	if _done() or Director.busy or not is_instance_valid(player) or player.dead:
		return
	var site := _p(_point("BasementPulse"))
	if player.position.distance_to(site) > 580.0:
		site = _p(_point("BasementPulse2"))
	SnowFX.sigil(fx_layer, site, 113.0, Color("#9ce4ffaa"), .95)
	await Director.wait(.95)
	if _done() or Director.busy or not is_instance_valid(player):
		return
	FX.ring(site, 115.0, Color("#e3f4ff"), .32)
	if player.position.distance_to(site) < 113.0:
		var hit := Combat.Hit.new()
		hit.damage = 1
		hit.direction = site.direction_to(player.position)
		player.take_hit(hit)


func _turn_winch() -> void:
	_set_enabled("winch", false)
	_gate_art.texture = _castle_texture("gate_open")
	Director.shake(.22)
	_complete("The loading grille is open. Enter the royal supply vault.")


func _supply_vault() -> void:
	var guarded := not bool(Game.flag("campaign_vault_watch_clear"))
	_interact("load_cart", "Load the food, medicine, and fuel", _point("LoadCart"), _load_cart,
		not _done() and not guarded)
	if _done():
		return
	if guarded:
		_goal("Defeat the vault guard. Frostia’s carts are waiting outside the loading door.")
		_encounter("campaign_vault_watch_clear", [["07", "Vault Guard", _point("VaultGuard"), 17],
			["17", "Frost Store Golem", _point("FrostStoreGolem"), 21]], func() -> void:
			_set_enabled("load_cart", true)
			_goal("Load food, medicine, and fuel at the marked supply shelves.", "load_cart"))
	else:
		_goal("Load food, medicine, and fuel at the marked supply shelves.", "load_cart")


func _load_cart() -> void:
	await Director.begin()
	await Director.pan(_p(_point("LoadCart2")), .55)
	await Director.say([
		"frostia: Grain on the first cart. Fuel at the back. Leave the medicine where the medic can reach it.",
		"scout: Somebody rang the royal bell. Isolde knows the store is open.",
		"isolde: Thieves in my stores. With a grave-book, no less. Stay where you are. I am coming down.",
		"frostia: If she reaches the loading door, she freezes the carts and the horses with them.",
		"knate: Then she doesn’t reach it. Take the road to the square. I’ll go up and give her something else to look at.",
		"frostia: …The throne room is up the vault stair. Don’t be a hero, Knate. Be quick.",
	])
	await Director.end()
	_set_enabled("load_cart", false)
	Game.add_item("frostveil_supplies")
	_complete("Frostia’s carts are rolling. Climb the vault stair to the throne room and keep Isolde’s eyes on you.")


# ----------------------------------------------------------- throne room
## Doc scene 12, part 3. No boss fight: Isolde freezes the hall and pins Knate
## down with frost volleys until Runa's shield stands in front of him. Seeing
## her old captain breaks her nerve, and she calls the mountain down instead.
## Knate escapes down the ice chute (src/ui/sled_run.gd).
func _throne_room() -> void:
	_decorate([
		["runner", [.5, .817], .12, false, true], ["runner", [.5, .538], .12, false, true],
		["throne", _point("Throne"), .07, true],
		["column", [.33, .47], .06, true], ["column", [.67, .47], .06, true],
		["column", [.33, .74], .06, true], ["column", [.67, .74], .06, true],
		["candle", [.41, .27], .04, false], ["candle", [.59, .27], .04, false],
	])
	if _done():
		return
	if Game.flag("campaign_throne_isolde_fled"):
		_open_chute()
		return
	_interact("approach", "Walk up to the empty throne", _point("ApproachThrone"), _confront_isolde)
	_goal("The throne room is empty. Walk up the carpet and wait for the Queen.", "approach")


func _confront_isolde() -> void:
	_set_enabled("approach", false)
	if _guides.has("back"):
		_set_enabled("back", false)
	await Director.begin()
	FX.smoke(_p(_point("Isolde")), Color(0.7, 0.9, 1.0, 0.9), 30, 1.2)
	Audio.sfx("summon", -4.0)
	_npc("01", "Isolde", _point("Isolde"), "", Callable(), 185)
	(_actors["Isolde"] as NPC).interact.set_enabled(false)
	await Director.pan(_p(_point("Isolde")), .65)
	await Director.say([
		"narrator: Frost runs down the pillars before she arrives. Then the Snow Queen is simply there, on the step below her own throne.",
		"isolde: A boy with a grave-book, standing on my carpet while my grain rolls out of the back door.",
		"knate: It was never your grain. It was theirs.",
		"isolde: Everything under this crown is mine to keep safe. Even from itself.",
		"isolde: You want to see what the crown does? Look.",
	])
	await Director.end()
	set_tint(Color("#b9d4ff"), 1.2)
	Director.shake(.3)
	Audio.sfx("metal_break", -6.0)
	for site in [[.33, .47], [.67, .47], [.33, .74], [.67, .74]]:
		FX.ring(_p(site), 160.0, Color("#d8f3ff"), .6)
	Game.set_flag("snow_summon", "dead_shieldmaiden")
	Game.add_necro(100)
	UI.toast("The Grimoire falls open at Runa’s page. Summon her and stand behind her shield.", Color("#bfe3ff"))
	_goal("Isolde freezes the hall. Summon Runa (3, then summon) and keep behind her shield.")
	_frost_timer = Timer.new()
	_frost_timer.wait_time = 2.4
	_frost_timer.autostart = true
	_frost_timer.timeout.connect(_frost_volley)
	add_child(_frost_timer)


func _runa_out() -> bool:
	var guard: Node = player.get("_summon") if is_instance_valid(player) else null
	return is_instance_valid(guard) and guard.has_method("guards")


func _frost_volley() -> void:
	var queen: NPC = _actors.get("Isolde")
	if Director.busy or not is_instance_valid(queen) or not is_instance_valid(player) or player.dead:
		return
	_isolde_volleys += 1
	if _runa_out():
		_volleys_with_runa += 1
		if _volleys_with_runa > 2:
			_isolde_shaken()
			return
	elif _isolde_volleys % 4 == 0 and Game.necro < 50.0:
		Game.add_necro(50)
		UI.toast("Runa’s page is glowing. Summon her!", Color("#bfe3ff"))
	var origin := queen.global_position + Vector2(0, -62)
	var aim := origin.direction_to(player.global_position)
	queen.set_facing(aim)
	FX.ring(queen.global_position, 135.0, Color("#a4d9ff"), .5)
	for index in range(-2, 3):
		var bolt := Projectile.new()
		bolt.speed = 560.0
		bolt.damage = 1
		bolt.source = queen
		add_fx(bolt)
		bolt.setup(origin + aim * 35.0, aim.rotated(index * .18), FX.soft_tex(), Color("#9de9ff"), .5)
	Audio.sfx_at("summon", queen.global_position, -8.0)


func _isolde_shaken() -> void:
	if is_instance_valid(_frost_timer):
		_frost_timer.queue_free()
	for effect in fx_layer.get_children():
		if effect is Projectile and effect.team == 1:
			effect.queue_free()
	await Director.begin()
	await Director.pan(_p(_point("HallCenter")), .6)
	await Director.say([
		"narrator: The frost breaks against a tower shield and goes nowhere. Isolde lowers her hand.",
		"isolde: That shield… I know that shield. I left her in the ice. I left her standing.",
		"runa: You did. I am still standing, Isolde.",
		"isolde: You… you dug her up?",
		"knate: She woke up on her own. She wanted to see who would kneel first.",
		"isolde: Every cook I sent him bought this kingdom one more winter alive. A dead captain doesn’t change that!",
		"runa: I refused to hand him one. You froze me for it. That is all that changed.",
		"isolde: …Then the mountain can have the both of you.",
		"narrator: She drives her staff into the dais. Far above, the snowfields on the castle roof tear loose.",
		"elsin: Knate! The ice chute by the east wall. Run!",
	])
	var queen: NPC = _actors.get("Isolde")
	if is_instance_valid(queen):
		FX.smoke(queen.global_position, Color(0.7, 0.9, 1.0, 0.9), 30, 1.2)
		queen.queue_free()
	await Director.end()
	Director.shake(.5)
	Audio.sfx("boom", -4.0)
	Game.set_flag("campaign_throne_isolde_fled")
	Game.save_game()
	_open_chute()


func _open_chute() -> void:
	_interact("chute", "Jump on the sled and ride the ice chute", _point("Chute"), _ride_chute)
	_goal("The roof is coming down. Reach the ice chute by the east wall!", "chute")


func _ride_chute() -> void:
	_set_enabled("chute", false)
	await _sled_escape()
	set_tint(Color("#f4ece0"), 1.0)
	_complete("You made it out with the last sacks from the vault. Catch up with Frostia’s carts at Assembly Square.")


## The escape down the ice chute (src/ui/sled_run.gd).
func _sled_escape() -> void:
	Director.busy = true
	player.set_controls(false)
	var run: Control = SledRunGame.new()
	UI.open_modal(run)
	await run.finished
	Director.busy = false
	player.set_controls(true)
	Game.set_flag("campaign_sled_escape")


func _assault() -> void:
	if _done():
		_finish_assault()
		return
	Audio.play_music("snow_town")
	_npc("02", "Frostia", _point("Frostia"), "", _start_assault)
	_npc("05", "Supply Carrier", _point("SupplyCarrier"), "The medicine goes to the west alley when the bell rings.")
	_npc("09", "Refugee Elder", _point("RefugeeElder"), "I can carry a sack to the gate, if I have a clear road.")
	_goal("Warn Frostia at Assembly Square. The gate watch saw royal soldiers following the carts.", "Frostia")


func _start_assault() -> void:
	if _boss_started or Director.busy:
		return
	_boss_started = true
	(_actors["Frostia"] as NPC).interact.set_enabled(false)
	await Director.begin()
	await Director.pan(_p(_point("StartAssault")), .65)
	_npc("01", "Isolde", _point("Isolde"), "", Callable(), 185)
	await Director.say([
		"isolde: Put the sacks down. The first house that shelters a thief will lose its roof before dawn.",
		"isolde: And the writ. Give me the writ. If Mortis learns it was taken, he will not come for you. He will come for me.",
		"knate: You sold him every cook in your kingdom.",
		"isolde: So he would leave my people alone! The crown keeps the winter, the winter keeps them close, and close is safe!",
		"frostia: West alley! Get the carriers and the medicine behind the wall.",
		"knate: Keep them moving. I’ll hold the square.",
	])
	await Director.end()
	_evacuate_square()
	if Game.flag("colonists_spared"):
		await _colonists_arrive()
	_goal("Hold the square while the carriers retreat. Defeat the Queen’s watch.")
	Audio.play_music("boss", .8)
	var remaining := [3]
	for foe in [["07", "Royal Advance", _point("RoyalAdvance"), 13], ["07", "Royal Shield Guard", _point("RoyalShieldGuard"), 13],
		["bowman", "Royal Square Archer", _point("RoyalSquareArcher"), 10]]:
		_enemy(foe[0], foe[1], foe[2], foe[3], func() -> void:
			remaining[0] -= 1
			if remaining[0] == 0:
				_engage_queen())


## Payoff of the longhouse mercy: Nessa's workers hold the west alley.
func _colonists_arrive() -> void:
	_npc("21", "Nessa", _point("Nessa"), "We gave our word. The alley is ours.")
	_npc("20", "Colony Elder", _point("ColonyElder"), "Get the children behind us.")
	UI.toast("Nessa’s workers have come down from the longhouse to guard the west alley.", Color("#f2d38c"))
	await Director.say([
		"nessa: You fed my boy when you had nothing. We keep our word in the colony.",
		"frostia: …The workers? Fighting for us?",
		"knate: Fighting for the same thing you are.",
	])


# ----------------------------------------------------------------- warmth
func _start_blizzard(fires: Array) -> void:
	if is_instance_valid(_warmth):
		return
	_warmth = WarmthMeter.new()
	add_actor(_warmth, Vector2.ZERO)
	for f in fires:
		_warmth.call("add_brazier", _p(f))


func _stop_blizzard() -> void:
	if is_instance_valid(_warmth):
		_warmth.call("stop")
	_warmth = null


## At half health Isolde calls a blizzard over the square. The rebels light
## two braziers; stay near them between attacks.
func _queen_blizzard(hp: int, max_hp: int, queen: Enemy) -> void:
	if not is_instance_valid(queen) or queen.dead or hp > max_hp / 2 or queen.get_meta("blizzard", false):
		return
	queen.set_meta("blizzard", true)
	_start_blizzard([_point("Brazier"), _point("Brazier2")])
	UI.toast("Isolde calls a blizzard! Frostia’s people light braziers. Warm up between attacks.", Color("#ffd7a8"))


func _evacuate_square() -> void:
	var carrier: NPC = _actors["Supply Carrier"]
	var elder: NPC = _actors["Refugee Elder"]
	await Director.walk_all([[carrier, [_p(_point("EvacuateSquare")), _p(_point("EvacuateSquare2"))]],
		[elder, [_p(_point("EvacuateSquare3")), _p(_point("EvacuateSquare4")), _p(_point("EvacuateSquare5"))]]], 365)
	carrier.queue_free()
	elder.queue_free()
	UI.toast("The carriers reached the west alley.")


func _engage_queen() -> void:
	var herald: NPC = _actors["Isolde"]
	var where := herald.position / bounds.size
	herald.queue_free()
	var queen := _enemy("01", "Isolde, the Snow Queen", [where.x, where.y], 60, _queen_defeated)
	queen.hp_changed.connect(_duel_second_phase.bind(queen), CONNECT_DEFERRED)
	queen.hp_changed.connect(_queen_blizzard.bind(queen), CONNECT_DEFERRED)
	_boss_active = true
	UI.show_boss_bar(queen)
	_goal("Defeat Isolde in the square. Step out of her frost circles before they strike.")


func _queen_defeated() -> void:
	_stop_blizzard()
	_boss_active = false
	UI.hide_boss_bar()
	for effect in fx_layer.get_children():
		if effect is Projectile and effect.team == 1:
			effect.queue_free()
	await Director.begin()
	await Director.pan(_p(_point("QueenDefeated")), .65)
	await Director.say([
		"narrator: Isolde’s crown cracks down the middle. She drops to her knees in the snow, just a tired woman now, with nothing left to command.",
		"narrator: Water drips from the roofs. For the first time in eleven years, the ice on the square begins to soften.",
		"frostia: We don’t kill kneeling people in this town. She’ll answer to the assembly.",
		"frostia: …Knate. The one with the shield, in the square. That was Runa. I’d know how she stands anywhere.",
		"knate: She said to tell you she never knelt.",
		"frostia: No. She never did. Keep her close. Bring the cooks home with her.",
		"frostia: The carriers are safe. And with the castle’s seed I can cook tonight, the old way. The workers will feel hunger like people again.",
		"knate: Leave the sacks here. The people who grew that grain get to decide where it goes.",
		"icetusk: The scout gave me the landing order. I’ve rigged a boat for the far quay. Come down when you’re ready to find Elara.",
		"icetusk: …And I’m coming with you. My father is on that list.",
		"frostia: Icetusk…",
		"knate: We’ll talk about it at the quay.",
	])
	set_tint(Color("#f4ece0"), 2.5)
	await Director.end()
	Game.remove_item("frostveil_supplies")
	Game.set_flag("episode2_complete")
	_complete("Leave the square for the far quay.")
	_finish_assault()


func _finish_assault() -> void:
	Quests.complete(QUEST)
	_interact("departure", "Board Icetusk’s boat for the far quay", _point("ForwardExit"),
		func() -> void: Game.use_door(level_id, "departure", "snow_ending"))
	_guide("departure")
	Game.save_game()
