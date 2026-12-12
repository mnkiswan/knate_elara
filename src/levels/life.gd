class_name Life
extends RefCounted
## CHAPTER — "Seasons in the Heartwood"
## The slow-life middle of Arc 1: after the first dinner and before Mortis
## comes, Knate and Elara live together through four seasons. Each season is
## one playable day:
##   morning at Elara's Glade → an outing on a map you already know →
##   evening back home → time passes → next season.
## After the fourth evening, the original final night (and the abduction) plays.
##
## State lives in Game flags so it saves and survives Continue:
##   life_day  1..4   which season
##   life_step "morning" | "out" | "evening" | "rest"
##   life_over true once all four seasons are done
##
## Open roam: the Seasons never start on their own. After the first night,
## and again after each season's evening, Knate and Elara are "resting": free
## days at home and around the Heartwood (jobs, market, forest events) for as
## long as you like. Sleeping at home starts a new day; the season gate at
## the garden starts the next season when you choose.

const DAYS := {
	1: {"season": "Spring", "title": "Market Day", "level": "village", "lead": "knate",
		"place": "Willowmere Market", "tint": Color(1.0, 0.97, 0.92), "fx": "petals"},
	2: {"season": "Summer", "title": "The Fishing Contest", "level": "falls", "lead": "elara",
		"place": "the Whispering Falls", "tint": Color(1.0, 0.98, 0.88), "fx": "fireflies"},
	3: {"season": "Autumn", "title": "The Harvest", "level": "maze", "lead": "knate",
		"place": "the Bramble Maze", "tint": Color(1.0, 0.86, 0.7), "fx": "leaves"},
	4: {"season": "Winter", "title": "Where We Met", "level": "clearing", "lead": "elara",
		"place": "the Heartwood Clearing", "tint": Color(0.72, 0.8, 1.0), "fx": "snow"},
}
const LAST_DAY := 4
const MORNING_TINT := Color(1.0, 0.95, 0.86)
const DUSK_TINT := Color(1.0, 0.72, 0.55)


static func active() -> bool:
	return int(Game.flag("life_day", 0)) >= 1 and step() != "rest" and not Game.flag("life_over") and not Game.flag("abducted")


## Free days: after the first night, between seasons, until you choose to go on.
static func resting() -> bool:
	return str(Game.flag("first_bed", "")) != "" and not active() and not Game.flag("life_over") and not Game.flag("abducted")


## The season the gate will start next (1..4).
static func next_season() -> int:
	return clampi(day(), 1, LAST_DAY)


static func day() -> int:
	return int(Game.flag("life_day", 0))


static func info() -> Dictionary:
	return DAYS.get(day(), DAYS[1])


static func step() -> String:
	return str(Game.flag("life_step", "morning"))


## The player leads; the other follows.
static func party() -> Array:
	var lead: String = info().lead
	return [lead, "elara" if lead == "knate" else "knate"]


## Called right after the first dinner: free days until you choose a season.
static func rest() -> void:
	Game.set_flag("life_step", "rest")
	Quests.start("roam", "Life in the Heartwood", "Live day to day: jobs, the market, the forest. When you're ready, begin the next season at the garden gate.", 0, false)


## The player chose to go on: the next season's morning starts.
static func begin() -> void:
	var n := next_season()
	Quests.complete("roam")
	Game.set_flag("life_day", n)
	Game.set_flag("life_step", "morning")
	Quests.start("seasons", "Seasons in the Heartwood", "Live with Elara through the seasons.", LAST_DAY)
	if n > 1:
		Quests.set_progress("seasons", n - 1)


static func _say_as(npc_name: String, lines: Array) -> void:
	UI.dialogue.name_override["villager"] = npc_name
	await Director.say(lines)
	UI.dialogue.name_override.erase("villager")


static func _quiet_level(lvl: Level) -> void:
	for e in lvl.get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	var exits := lvl.get_node_or_null("Exits")
	if exits:
		for ex in exits.get_children():
			ex.set("enabled", false)
			ex.set("locked_message", "Not today — " + ("Elara" if info().lead == "knate" else "Knate") + " has plans for us.")


static func _reset_trail(lvl: Level) -> void:
	if lvl.buddy and lvl.buddy.has_method("reset_trail"):
		lvl.buddy.reset_trail()


static func _go_home(lvl: Level) -> void:
	Game.set_flag("life_step", "evening")
	Game.set_objective(null)
	await lvl.get_tree().create_timer(0.4, false).timeout
	Game.goto_level("home", "start", 1.0)


# ===================================================================== HOME
static func home(lvl: Level) -> void:
	var d := info()
	var elara: Actor = lvl.player if d.lead == "elara" else lvl.buddy
	var knate: Actor = lvl.buddy if d.lead == "elara" else lvl.player
	if step() == "evening":
		await _evening(lvl, elara, knate)
		return
	# Morning (also used if you come home before setting out)
	Game.set_flag("life_step", "morning")
	lvl.set_tint(MORNING_TINT.lerp(d.tint, 0.62), 0.01)
	lvl.player.global_position = lvl.marker("cook") + Vector2(40, 60)
	lvl.buddy.global_position = lvl.marker("cook") + Vector2(-90, 90)
	_reset_trail(lvl)
	lvl.camera.snap_to_target()
	if not Game.flag("life_morning_%d" % day()):
		Game.set_flag("life_morning_%d" % day())
		Audio.play_music("hearth", 0.5)
		await UI.chapter_card(d.season, d.title, 2.0)
		await Director.begin()
		knate.face(elara)
		elara.face(knate)
		await Director.say(_morning_lines(day()))
		await Director.end()
	Quests.start("life_out", d.season + " — " + d.title, "Set out for " + d.place + " (garden gate).")
	_make_gate(lvl, d)
	HomeLife.open(lvl)


static func _make_gate(lvl: Level, d: Dictionary) -> void:
	var gate := Node2D.new()
	gate.position = lvl.marker("gate")
	var it := Interactable.new()
	it.prompt = "Set out for " + d.place
	it.prompt_height = 110.0
	it.radius = 190.0
	it.one_shot = true
	gate.add_child(it)
	lvl.world.add_child(gate)
	Game.set_objective(gate.global_position)
	it.interacted.connect(func(_b: Node) -> void:
		Game.set_flag("life_step", "out")
		Game.set_objective(null)
		Game.goto_level(d.level, "start", 0.8))


static func _morning_lines(n: int) -> Array:
	match n:
		1:
			var bed := str(Game.flag("first_bed", ""))
			var floor_joke := []
			if bed != "" and not Game.flag("roam_intro"):
				floor_joke = [
					"narrator: Morning. Knate is not on " + bed + ". Knate is on the floor, wrapped in every blanket in the house.",
					"elara/shock: Knate! Why are you on the FLOOR?",
					"knate/annoyed: …I started on " + bed + ". I don't know what happened.",
					"elara/laugh: Sky-boys. Breakfast is in the garden, sleepy-head. Honey bread, still warm.",
				]
			return floor_joke + [
				"narrator: Morning in the Heartwood. Birdsong, and the smell of something baking.",
				"elara/excited: Up, up, sleepy-head! It's market day in Willowmere.",
				"knate/annoyed: The sun isn't even properly up yet…",
				"elara/laugh: The Tree-Folk rise with the sap. You'll get used to it.",
				"elara/default: I need three errands done: honey cakes to Old Fern, apples from Pip, and Weaver Wynne has something for you.",
				"knate/thinking: For me?",
				"elara/flustered: W-well, you can't keep walking around in that scorched old hoodie forever. Go on — I'll come along.",
				"elara/thinking: Oh — and if Old Fern starts on his gossip, don't believe a word. He says a cook went missing over in Oakhollow.",
				"knate/worried: Missing?",
				"elara/default: Cooks wander off to marry bakers all the time. It's just a story.",
			]
		2:
			return [
				"narrator: Summer came to the Heartwood like a long, warm breath.",
				"elara/excited: Knate! Today is the Whispering Falls fishing contest. You and me.",
				"knate/grin: A contest? You do know I'm going to win.",
				"elara/laugh: You've caught exactly zero fish in your entire life.",
				"knate/annoyed: …I've watched you catch plenty. That's basically practice.",
				"elara/bliss: Then watch closely, Knate-from-nowhere. Loser cooks dinner!",
				"elara/worried: …Be kind to Brannoch if he's at the falls. His brother Rook took the castle road last spring and never came home.",
				"knate/thinking: The castle road. Draegon's castle?",
				"elara/default: Nobody says that name out loud. Come on — fish don't wait.",
			]
		3:
			return [
				"narrator: The leaves turned gold, then red, then gold again in the late sun.",
				"elara/happy: Harvest time! The bramble-berries are fat and ready in the maze.",
				"knate/default: The maze that keeps out deer. And boys from nowhere.",
				"elara/laugh: You remembered! This time you lead. If you get us lost, you carry the baskets.",
				"knate/determined: I won't get us lost. Probably.",
				"elara/thinking: …The Elder stopped me at the Three Statues last night. After I left the offering.",
				"elara/worried: He said: 'Your food is too good, child. Something on the other side has learned your name.'",
				"knate/worried: That doesn't sound like a joke.",
				"elara/laugh: He's a thousand years old — everything sounds like a prophecy. Baskets, Knate!",
			]
		4:
			return [
				"narrator: Snow fell on the Heartwood. The Tree-Folk slowed, and slept, and dreamed.",
				"elara/default: Knate… come for a walk with me? There's somewhere I want to go.",
				"knate/worried: In this cold? Where?",
				"elara/thinking: You'll see. Just follow me — for once.",
				"knate/happy: I always follow you.",
				"elara/flustered: …Wear the cloak. Wynne will cry if you freeze in it.",
			]
	return []


static func _evening(lvl: Level, elara: Actor, knate: Actor) -> void:
	lvl.set_tint(DUSK_TINT, 0.01)
	knate.global_position = lvl.marker("knate_seat")
	elara.global_position = lvl.marker("elara_seat")
	knate.face(elara)
	elara.face(knate)
	_reset_trail(lvl)
	lvl.camera.snap_to_target()
	if lvl.has_method("_food_on_table"):
		lvl.call("_food_on_table")
	FX.ambient("fireflies", lvl.camera)
	Audio.play_music("hearth", 0.8)
	await Director.begin()
	await Director.pan(lvl.marker("table") + Vector2(0, -40), 1.2)
	await Director.say(_evening_lines(day()))
	await Director.end()
	Quests.progress("seasons")
	var next := day() + 1
	await UI.fade_out(1.0)
	await UI.narrate(_passage_lines(day()), 2.0)
	Jobs.new_day()
	if next > LAST_DAY:
		Game.set_flag("life_over")
		Quests.complete("seasons")
	else:
		Game.set_flag("life_day", next)
		rest()
	Game.goto_level("home", "start", 0.05)


static func _evening_lines(n: int) -> Array:
	match n:
		1:
			return [
				"narrator: Supper: Pip's apples baked with Old Fern's honey.",
				"elara/thinking: Knate… you never talk about where you came from. Before the sky spat you out.",
				"knate/worried: …There was a castle. Aldermere. My grandfather was the king.",
				"elara/shock: A real king? So you're a prince?!",
				"knate/default: I was. The night I fell, our own soldiers turned on us. He opened a portal so I could get away.",
				"knate/cry: The last thing he did was send me here. I don't even know if he's alive.",
				"elara/worried: …",
				"elara/default: Then he sent you somewhere safe. He must love you more than anything.",
				"knate/thinking: …You think so?",
				"elara/happy: I know so. And until you find him, you've got a home here. With me.",
			]
		2:
			return [
				"narrator: Knate lost the contest. Badly. And so, for the first time in his life, Knate cooked.",
				"knate/worried: It's… supposed to be that colour. Probably.",
				"elara/thinking: It's black, Knate.",
				"knate/annoyed: Crispy. It's crispy.",
				"narrator: Elara takes a bite. She chews for a long, long time.",
				"elara/laugh: Ha… hahaha! It's terrible! It's the worst fish in the whole Heartwood!",
				"knate/laugh: Then why are you still eating it?!",
				"elara/bliss: …Because you made it for me.",
				"knate/happy: …",
			]
		3:
			return [
				"narrator: That night the berries simmered with wild honey while the fire crackled low.",
				"knate/thinking: Elara — that tune you always hum while you cook. What is it?",
				"elara/flustered: You noticed that? It's an old Tree-Folk song. My mother sang it to the seedlings.",
				"elara/default: It's about a tree that waits a hundred years for a bird to land on it. When the bird finally comes, it stays.",
				"knate/default: Teach me?",
				"narrator: She hums. He hums back, off-key. She laughs, and starts again — slower, just for him.",
				"elara/happy: Not bad. For a bird.",
				"knate/grin: Does that make you the tree?",
				"elara/flustered: E-eat your berries!",
			]
		4:
			return [
				"narrator: Snow on the roof. Stew on the fire. The vine bracelet warm on Knate's wrist.",
				"elara/default: Knate. Do you still look at the sky? For a way home?",
				"knate/thinking: …Every night, at first.",
				"knate/happy: Not anymore. I think I stopped the night you laughed at my fish.",
				"elara/bliss: …Good.",
				"narrator: In Knate's bag, the purple book lies very still. Its pages are still empty. For now.",
				"narrator: Far off, at the Three Statues, the offering candles go out one by one — though there is no wind.",
			]
	return []


static func _passage_lines(n: int) -> Array:
	match n:
		1:
			return ["Spring rains washed the Heartwood green.", "Knate learned the names of the trees, one by one."]
		2:
			return ["The long summer days grew short.", "Knate learned to fish. Elara never let him cook again."]
		3:
			return ["The last red leaves fell.", "The Tree-Folk song stayed in Knate's head long after the fire went out."]
		4:
			return ["Winter melted. The seasons turned again… and again."]
	return []


# ===================================================================== FREE DAYS
const BED_SPOT := Vector2(3300, 1800)


static func free_home(lvl: Level) -> void:
	var nxt: Dictionary = DAYS[next_season()]
	lvl.set_tint(MORNING_TINT, 0.01)
	lvl.set_exit("East", true, false)
	rest()
	var today := Jobs.day()
	if not Game.flag("roam_morning_%d" % today):
		Game.set_flag("roam_morning_%d" % today)
		if lvl.player and lvl.buddy:
			lvl.player.global_position = lvl.marker("cook") + Vector2(40, 60)
			lvl.buddy.global_position = lvl.marker("cook") + Vector2(-90, 90)
			_reset_trail(lvl)
			lvl.camera.snap_to_target()
		Audio.play_music("hearth", 0.5)
		await Director.begin()
		if lvl.player and lvl.buddy:
			lvl.player.face(lvl.buddy)
			lvl.buddy.face(lvl.player)
		if not Game.flag("roam_intro"):
			Game.set_flag("roam_intro")
			await Director.say(_free_intro_lines())
		else:
			await Director.say(_free_morning_lines(today, nxt))
		await Director.end()
	HomeLife.open(lvl)
	_bed(lvl)
	_season_gate(lvl, nxt)


static func _free_intro_lines() -> Array:
	var lines := []
	var bed := str(Game.flag("first_bed", ""))
	if bed != "":
		lines = [
			"narrator: Morning. Knate is not on " + bed + ". Knate is on the floor, wrapped in every blanket in the house.",
			"elara/shock: Knate! Why are you on the FLOOR?",
			"knate/annoyed: …I started on " + bed + ". I don't know what happened.",
			"elara/laugh: Sky-boys. Breakfast is in the garden, sleepy-head. Honey bread, still warm.",
		]
	return lines + [
		"elara/default: So. You live here now. Nobody's going to tell you what to do with your day.",
		"knate/thinking: …Not even you?",
		"elara/laugh: Especially not me. Well — mostly not me.",
		"elara/happy: The notice board in Willowmere always has work. The farmers and gardeners need hands. The forest has things to find.",
		"elara/default: Sleep at home when you're tired, and a new day starts. And when you're ready for something bigger…",
		"elara/excited: …meet me at the garden gate. Spring market day is coming, and I have plans for you.",
	]


static func _free_morning_lines(today: int, nxt: Dictionary) -> Array:
	var openers := [
		["elara/happy: Morning, sleepy-head. What shall we do today?", "knate/grin: Something that pays. I saw Baker Hazel eyeing my arms."],
		["elara/default: Tea's on the stove. The board in town will have new jobs by now.", "knate/default: And the forest will have new mushrooms."],
		["narrator: A slow morning. Birdsong, warm bread, nowhere to be.", "elara/bliss: I could get used to days like this."],
		["elara/thinking: Thorn says the forest is restless today. Be careful out there.", "knate/determined: I'm always careful.", "elara/laugh: You're NEVER careful."],
	]
	var lines: Array = openers[today % openers.size()].duplicate()
	lines.append("elara/default: Whenever you're ready, %s waits at the garden gate: %s." % [nxt.season, nxt.title])
	return lines


## A bed for free days: sleep, and a new day starts at home.
static func _bed(lvl: Level) -> void:
	var n := Node2D.new()
	n.position = Heartwood.snap(lvl, BED_SPOT, 24.0)
	lvl.world.add_child(n)
	var it := Interactable.new()
	it.prompt = "Sleep until tomorrow"
	it.prompt_height = 110.0
	it.radius = 170.0
	it.one_shot = true
	n.add_child(it)
	it.interacted.connect(func(_b: Node) -> void: sleep(lvl))


static func sleep(lvl: Level) -> void:
	Game.set_objective(null)
	await UI.fade_out(1.0)
	await UI.narrate(["The fire burns low. The Heartwood sleeps."], 1.4)
	Jobs.new_day()
	if lvl.is_inside_tree():
		Game.goto_level("home", "start", 0.05)


## The garden gate starts the next season, only when you choose it.
static func _season_gate(lvl: Level, nxt: Dictionary) -> void:
	var gate := Node2D.new()
	gate.position = lvl.marker("gate")
	var it := Interactable.new()
	it.prompt = "Begin %s: %s (story)" % [nxt.season, nxt.title]
	it.prompt_height = 110.0
	it.radius = 150.0
	it.one_shot = true
	gate.add_child(it)
	lvl.world.add_child(gate)
	gate.add_to_group("season_gate")
	it.interacted.connect(func(_b: Node) -> void:
		begin()
		Game.set_objective(null)
		Game.goto_level("home", "start", 0.8))


# ===================================================================== OUTINGS
## Each outing map calls this at the top of _start().
static func outing(lvl: Level) -> void:
	var d := info()
	_quiet_level(lvl)
	lvl.set_tint(d.tint, 0.01)
	if step() != "out":
		# Arrived some other way (e.g. Continue) — treat as on the outing.
		Game.set_flag("life_step", "out")
	Quests.complete("life_out")
	match day():
		1:
			await _market(lvl)
		2:
			await _fishing(lvl)
		3:
			await _harvest(lvl)
		4:
			await _walk(lvl)


# --- Spring: Market day in Willowmere (Knate leads) --------------------------
const ERRANDS := {
	"Villager6": "fern",
	"Villager1": "pip",
	"Villager9": "ysolde",
}


static func _market(lvl: Level) -> void:
	Audio.play_music("treefolk", 0.6)
	await Director.begin()
	await Director.say([
		"elara/happy: Market day! Smell that — fresh bread, sap-candy, river-mint…",
		"knate/grin: You're drooling.",
		"elara/annoyed: I am NOT. Errands, Knate. Old Fern, Pip, and Weaver Wynne.",
	])
	await Director.end()
	Quests.start("life_errands", "Market Day", "Run Elara's errands: Old Fern, Pip and Weaver Wynne.", 3)
	for node_name in ERRANDS:
		var npc := lvl.get_node_or_null("World/" + node_name) as NPC
		if npc == null:
			continue
		npc.custom_talk = true
		npc.talked.connect(func(n: NPC) -> void: _errand(lvl, n, ERRANDS[node_name]))
	_guide_errand(lvl)
	while not Quests.is_done("life_errands"):
		await Quests.quest_completed
	await Director.begin()
	await Director.say([
		"elara/bliss: All done! And look at you — a proper Tree-Folk cloak.",
		"knate/worried: Does it… look alright?",
		"elara/flustered: It looks fine. Good. Very… fine. Let's go home!",
	])
	await Director.end()
	await _go_home(lvl)


static func _guide_errand(lvl: Level) -> void:
	for node_name in ERRANDS:
		if not Game.flag("errand_" + ERRANDS[node_name]):
			var npc := lvl.get_node_or_null("World/" + node_name) as Node2D
			if npc:
				Game.set_objective(npc.global_position)
				return
	Game.set_objective(null)


static func _errand(lvl: Level, npc: NPC, id: String) -> void:
	if Game.flag("errand_" + id):
		await _say_as(npc.display_name, Array(npc.lines))
		return
	Game.set_flag("errand_" + id)
	match id:
		"fern":
			await _say_as(npc.display_name, [
				"villager: Elara's honey cakes! Oh, bless that girl.",
				"villager: And you must be the sky-boy she's been cooking for every night. Hm-hm-hm.",
				"knate/worried: She— it's not— we just live in the same— it's a big tree!",
				"elara/laugh: Old Fern, stop teasing him.",
				"villager: Teasing? I'm 900 years old, dear. I'm simply observing.",
			])
		"pip":
			await _say_as(npc.display_name, [
				"villager: Apples for Elara? Course! Only — my baskets are stuck up in the branches again.",
				"narrator: Knate climbs. Knate slips. Knate catches the basket on the way down — mostly with his face.",
				"elara/laugh: My hero.",
				"knate/annoyed: …Thank you, Pip.",
				"villager: Ha! You'll make a fine Tree-Folk yet, lad. Here — the reddest ones are for her.",
			])
		"ysolde":
			await _say_as(npc.display_name, [
				"villager: There he is. Arms out, boy. Let's see if my measurements were right.",
				"narrator: Wynne shakes out a cloak of soft green leaf-silk, stitched with tiny silver vines.",
				"knate/shock: This is for me?",
				"villager: Elara asked for it two moons ago. She chose the colour herself.",
				"elara/flustered: Wynne! You weren't supposed to tell him that!",
				"knate/happy: …Thank you. Both of you.",
			])
			Game.add_item("leaf_cloak")
	Audio.sfx("quest_new", -6.0)
	Quests.progress("life_errands")
	_guide_errand(lvl)


# --- Summer: Fishing contest at the Falls (Elara leads) ----------------------
static func _fishing(lvl: Level) -> void:
	lvl.set("_remarked", true)
	await Director.begin()
	await Director.say([
		"elara/excited: The rules: three fish. Whoever lands them first wins. Ready… go!",
		"knate/determined: I'm going to— hey, wait, you only brought ONE rod!",
		"elara/laugh: Did I? How careless of me. You can cheer.",
		"knate/annoyed: …Go Elara.",
	])
	await Director.end()
	for n in ["Spot1", "Spot2", "Spot3"]:
		var sp := lvl.world.get_node_or_null(n)
		if sp:
			sp.set("quest_id", "life_fish")
			sp.set("fish_left", maxi(1, int(sp.get("fish_left"))))
	Quests.start("life_fish", "The Fishing Contest", "Catch three fish at the Whispering Falls.", 3)
	_guide_fish(lvl)
	while not Quests.is_done("life_fish"):
		await Quests.quest_updated
		_guide_fish(lvl)
	await Director.begin()
	await Director.pan(Vector2(2380, 420), 1.6)
	await Director.say([
		"narrator: They sit on the warm stones by the waterfall, feet in the cold water.",
		"knate/thinking: Elara… how old are you, really? The Elder said Tree-Folk live a long time.",
		"elara/default: A hundred and seventy. Young, for us.",
		"knate/shock: A hundred and— I'm sixteen!",
		"elara/laugh: I know. You're a sapling.",
		"elara/worried: …It means one day you'll be old, and I'll still look like this. Tree-Folk think about that a lot.",
		"knate/default: Then I'd better make every summer count.",
		"elara/flustered: …Since when do you say things like that?",
		"knate/grin: Since I lost a fishing contest and have to cook tonight. I'm being brave.",
	])
	await Director.end()
	await _go_home(lvl)


static func _guide_fish(lvl: Level) -> void:
	for n in ["Spot1", "Spot2", "Spot3"]:
		var sp := lvl.world.get_node_or_null(n)
		if sp and int(sp.get("fish_left")) > 0:
			Game.set_objective(sp.global_position)
			return
	Game.set_objective(null)


# --- Autumn: Harvest in the Bramble Maze (Knate leads) -----------------------
static func _harvest(lvl: Level) -> void:
	await Director.begin()
	await Director.say([
		"elara/happy: Six handfuls should be enough for the whole winter jar. Lead the way, Sir Knate.",
		"knate/determined: Follow me. I know this maze now.",
	])
	await Director.end()
	var bushes := []
	for b in lvl.get_tree().get_nodes_in_group("bushes"):
		b.set("quest_id", "life_berries")
		bushes.append(b)
	Quests.start("life_berries", "The Harvest", "Gather bramble-berries in the maze.", 6)
	var said_lost := false
	while not Quests.is_done("life_berries"):
		for b in bushes:
			if is_instance_valid(b) and int(b.get("berries")) > 0:
				Game.set_objective((b as Node2D).global_position)
				break
		await lvl.get_tree().create_timer(0.5, false).timeout
		if not said_lost and Quests.is_active("life_berries") and int(Quests.quests["life_berries"].progress) >= 3:
			said_lost = true
			await Director.say([
				"elara/thinking: Knate… have we passed this hedge before?",
				"knate/worried: …No.",
				"elara/laugh: You're carrying the baskets.",
			])
	await Director.begin()
	await Director.say([
		"knate/default: Here. I saved this one for you.",
		"narrator: He holds out a single bramble-berry — the biggest, darkest, most perfect one in the maze.",
		"elara/shock: You… went through every bush for this?",
		"knate/grin: Every single one. Twice, apparently.",
		"elara/bliss: …It's the best one I've ever had.",
		"knate/laugh: You haven't even eaten it yet.",
		"elara/flustered: I don't need to! Baskets. Home. Now.",
	])
	await Director.end()
	await _go_home(lvl)


# --- Winter: Where they met — the Heartwood Clearing (Elara leads) -----------
static func _walk(lvl: Level) -> void:
	await Director.begin()
	await Director.say([
		"knate/shock: This is… the clearing. Where I fell.",
		"elara/default: Where I found you. Come — the exact spot.",
	])
	await Director.end()
	var spot := lvl.marker("knate_fall")
	Quests.start("life_walk", "Where We Met", "Walk with Elara to where she first found Knate.")
	Game.set_objective(spot)
	while lvl.player == null or lvl.player.global_position.distance_to(spot) > 260.0 or Director.busy:
		await lvl.get_tree().create_timer(0.25, false).timeout
	Quests.complete("life_walk")
	Game.set_objective(null)
	await Director.begin()
	var elara := lvl.player
	var knate := lvl.buddy
	await Director.walk(knate, spot + Vector2(110, 20))
	_reset_trail(lvl)
	knate.face(elara)
	elara.face(knate)
	await Director.pan(spot + Vector2(0, -60), 1.4, 1.1)
	await Director.say([
		"elara/default: You were lying right here. Purple hoodie, a sword with a skull on it, and a book with nothing inside.",
		"elara/laugh: I thought you were dead. Then you snored.",
		"knate/annoyed: I do NOT snore.",
		"elara/happy: You do. Every night. The whole tree hears it.",
		"elara/thinking: …I was so scared that day. Not of you. Of how much I wanted you to wake up.",
		"knate/shock: Elara…",
		"elara/flustered: Here. Hold out your wrist.",
		"narrator: She ties a thin green vine around his wrist. As they watch, a tiny white flower opens on it — in the middle of winter.",
		"elara/bliss: Tree-Folk give these to the people they want to keep. It'll bloom as long as I'm…",
		"elara/flustered: …As long as you're near home.",
		"knate/happy: Then I'll never take it off.",
	])
	Game.add_item("vine_bracelet")
	Audio.sfx("heal", -4.0)
	FX.soul(knate.global_position + Vector2(0, -100), Color(0.9, 1.0, 0.9, 0.8))
	await Director.wait(0.6)
	# A shadow over the happy moment
	Audio.sfx("heartbeat", -4.0)
	FX.ring(knate.global_position + Vector2(0, -80), 200.0, Color(0.7, 0.4, 1.0, 0.7), 0.8)
	(knate as Actor).flash(Color(0.7, 0.4, 1.0), 0.4)
	await Director.emote(knate, "?")
	await Director.say([
		"knate/thinking: (The book… it went cold for a moment. Like something far away just opened its eyes.)",
		"elara/worried: Knate? What's wrong?",
		"knate/happy: …Nothing. Just the snow. Let's go home.",
	])
	await Director.end()
	await _go_home(lvl)
