class_name Life
extends RefCounted
## The storm and first pie count as Day 1.
## Jobs owns the clock. A visit to another map never advances it.

const LAST_DAY := 52
const EVENTS := {
	1: "A Place to Stay", 2: "Hands in the Water", 3: "Two Places at the Table",
	5: "Market Day", 7: "The Fishing Contest", 10: "The Neighbours",
	15: "A Cooking Lesson", 20: "The Harvest", 30: "Grandfather's Hands",
	40: "The Waiting Tree", 50: "Where We Met", 51: "Plans for Tomorrow",
	52: "An Evening Together",
}
const OUTINGS := {
	5: {"level": "village", "lead": "knate", "place": "Willowmere Market"},
	7: {"level": "falls", "lead": "knate", "place": "Whispering Falls"},
	20: {"level": "maze", "lead": "knate", "place": "the Bramble Maze"},
	50: {"level": "clearing", "lead": "knate", "place": "Heartwood Clearing"},
}
const MORNING_TINT := Color(1.0, 0.96, 0.88)
const DUSK_TINT := Color(1.0, 0.72, 0.55)


static func day() -> int:
	return Jobs.day() if Game.flag("heartwood_calendar") else 0


static func step() -> String:
	return str(Game.flag("life_step", "rest"))


static func ongoing() -> bool:
	return day() > 0 and not Game.flag("life_over") and not Game.flag("abducted")


static func active() -> bool:
	return ongoing() and day() in OUTINGS and step() != "rest"


static func free_time() -> bool:
	return resting() and (not pending() or day() == LAST_DAY)


static func resting() -> bool:
	return ongoing() and not active()


static func info() -> Dictionary:
	return OUTINGS.get(day(), {})


static func party() -> Array:
	var lead: String = info().lead
	return [lead, "elara" if lead == "knate" else "knate"]


static func pending() -> bool:
	return ongoing() and day() in EVENTS and not Game.flag("story_day_%d" % day())


static func next_event() -> int:
	for date in EVENTS:
		if date > day():
			return date
	return LAST_DAY


static func start_calendar() -> void:
	Game.set_flag("heartwood_calendar")
	Game.set_flag("story_day_1")
	Game.set_flag("hw_day", 2)
	Game.set_flag("farm_minutes", 360)
	Game.set_flag("life_step", "rest")


static func migrate_save() -> void:
	if Game.flag("heartwood_calendar") or str(Game.flag("first_bed", "")) == "" or Game.flag("abducted"):
		return
	# Old checkpoints tracked the next outing separately from job resets.
	var index := clampi(int(Game.flag("life_day", 0)), 0, 4)
	var date: int = [1, 5, 7, 20, 50][index]
	if step() == "rest" and index > 0:
		date = [1, 1, 6, 8, 21][index]
	Game.set_flag("heartwood_calendar")
	Game.set_flag("hw_day", LAST_DAY if Game.flag("life_over") else date)
	Game.flags.erase("life_day")
	Quests.quests.erase("seasons")
	Quests.order.erase("seasons")
	if date == 1 and Game.flag("roam_intro"):
		Game.set_flag("story_day_1")
	if Quests.is_active("life_out") and active():
		Quests.quests.life_out.title = EVENTS[date]
	if resting():
		_roam_goal()


static func advance_to(date: int) -> void:
	if not resting() or not plated() or pending() or date != day() + 1 or date > next_event():
		return
	Jobs.new_day()
	_start_day()


static func _start_day() -> void:
	Game.set_flag("supper_basket", {})
	Game.set_flag("supper_desk", {})
	Game.set_flag("life_step", "morning" if day() in OUTINGS else "rest")
	if active():
		Quests.complete("roam")
	else:
		_roam_goal()


# Each date has a fixed menu, including after a save reload. The arrival
# pie is cooked through the custom first-night sequence.
const MENU := ["veg_stew", "pilaf", "curry", "porridge", "fruit_salad", "berry_tart", "fish_pie", "honey_pancakes"]
const STORY_MENU := {
	1:"fish_pie", 2:"pilaf", 3:"porridge", 5:"fruit_salad", 7:"herb_trout",
	10:"garden_omelet", 15:"curry", 20:"berry_tart", 30:"apple_cakes",
	40:"honey_pancakes", 50:"mushroom_broth", 51:"tomato_rice", 52:"veg_stew"
}


static func dinner(date := 0) -> String:
	if date <= 0:
		date = maxi(1, day())
	return STORY_MENU.get(date, MENU[(date - 1) % MENU.size()])


static func plated() -> bool:
	return int(Game.flag("supper_ready", 0)) == day() and ongoing()


static func market_food(item: String) -> void:
	if not free_time() or plated():
		return
	for part in HomeLife.RECIPES[dinner()].need:
		if item in part[0]:
			_roam_goal()
			return


static func desk() -> Dictionary:
	return Game.flag("supper_desk", {})


# Each group accepts any mix of its listed substitutes.
static func shopping() -> Dictionary:
	var wanted := {}
	if plated():
		return wanted
	var basket: Dictionary = Game.flag("supper_basket", {})
	var reserved := desk()
	for part in HomeLife.RECIPES[dinner()].need:
		var left := int(part[1])
		for food in part[0]:
			left -= HomeLife.stored(food) + Game.item_count(food) + int(basket.get(food, 0)) + int(reserved.get(food, 0))
		if left > 0:
			var item: String = part[0][0]
			wanted["trout" if item == "fish" else item] = left
	return wanted


# A partial delivery does not change the shopping list, but it does
# change the next stop while the pair are in the kitchen.
static func has_delivery() -> bool:
	if plated():
		return false
	var reserved := desk()
	var basket: Dictionary = Game.flag("supper_basket", {})
	for part in HomeLife.RECIPES[dinner()].need:
		var left := int(part[1])
		var available := 0
		for food in part[0]:
			left -= int(reserved.get(food, 0))
			available += HomeLife.stored(food) + Game.item_count(food) + int(basket.get(food, 0))
		if left > 0 and available > 0:
			return true
	return false


static func supper_hint() -> String:
	if plated():
		return "Come sit with me upstairs before it gets cold."
	var missing := shopping()
	if missing.is_empty():
		if HomeLife.can_cook(dinner()):
			return "Everything's laid out. Meet me at the stove and we'll start."
		return "That's everything. Let's put it on the kitchen desk upstairs."
	var item: String = missing.keys()[0]
	var food := Items.name_of(item).to_lower()
	for merchant in Market.MERCHANTS.values():
		if item in merchant.sells:
			return "Let's get %s. Try %s for %d coins each, or collect our free share in Willowmere." % [food, merchant.shop, Items.price(item)]
	return "Let's look for %s in the Willowmere trading lanes." % food


static func supper_goal() -> String:
	var name := Items.name_of(dinner())
	if plated():
		return "Share %s at the upstairs kitchen table to end Day %d." % [name, day()]
	var needed := shopping()
	if needed.is_empty():
		if not HomeLife.can_cook(dinner()):
			return "Lay out the ingredients for %s on the upstairs kitchen desk." % name
		return "Cook %s together at the upstairs stove." % name
	var parts := PackedStringArray()
	for id in needed:
		parts.append("%d× %s" % [needed[id], Items.name_of(id)])
	return "%s • Buy or gather in Willowmere: %s." % [name, ", ".join(parts)]


static func _roam_goal() -> void:
	var text := supper_goal() if free_time() else "Meet Elara in the glade."
	Quests.start("roam", "Life in the Heartwood", text, 0, false)
	Quests.set_text("roam", text)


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
	await lvl.get_tree().create_timer(0.4, false).timeout
	next_scene()


# ===================================================================== HOME
static func home(lvl: Level) -> void:
	var d := info()
	var elara: Actor = lvl.player if d.lead == "elara" else lvl.buddy
	var knate: Actor = lvl.buddy if d.lead == "elara" else lvl.player
	if step() == "evening":
		next_scene()
		return
	# Morning (also used if you come home before setting out)
	Game.set_flag("life_step", "morning")
	lvl.set_tint(MORNING_TINT, 0.01)
	lvl.player.global_position = lvl.marker("cook") + Vector2(40, 60)
	lvl.buddy.global_position = lvl.marker("cook") + Vector2(-90, 90)
	_reset_trail(lvl)
	lvl.camera.snap_to_target()
	if not Game.flag("outing_intro_%d" % day()):
		Audio.play_music("hearth", 0.5)
		await Director.begin(false)
		await day_card()
		if not is_instance_valid(lvl) or Game.level != lvl or not lvl.is_inside_tree():
			return
		knate.face(elara)
		elara.face(knate)
		await Director.say(_morning_lines(day()))
		Game.set_flag("outing_intro_%d" % day())
		await Director.end()
	Quests.start("life_out", EVENTS[day()], "Set out for " + d.place + " (garden gate).")
	_make_gate(lvl, d)
	if Game.story_mode() and day() == 7:
		for detail in [
			["rod",lvl.marker("cook")+Vector2(-280,110),"Check the fishing gear","fishing_hook","knate/thinking: Two rods. Two contestants. I have a bad feeling about this."],
			["letter",lvl.marker("table"),"Read the note","feather","narrator: In looping green ink, a dinner recipe. Underlined twice, in smaller letters, let him try."],
			["scarf",lvl.marker("door"),"Straighten the scarf","scarf","elara/happy: He hung it exactly where I could reach it."]
		]:
			if not Game.flag("noticed_"+detail[0]):
				var detail_spot := Heartwood.glow_item(lvl,detail[3],detail[1],"","",detail[2])
				detail_spot.interacted.connect(_notice.bind(detail[0], detail[4]))
	HomeLife.open(lvl)


static func _notice(_by: Node, detail: String, line: String) -> void:
	Game.set_flag("noticed_"+detail)
	await Director.say([line])


static func _make_gate(lvl: Level, d: Dictionary) -> void:
	var gate := Node2D.new()
	gate.position = lvl.marker("gate")
	var it := Interactable.new()
	it.prompt = "Set out for " + d.place
	it.prompt_height = 110.0
	it.radius = 190.0
	it.one_shot = true
	gate.add_child(it)
	it.add_to_group("outing_departure")
	lvl.world.add_child(gate)
	Game.set_objective(gate.global_position)
	it.interacted.connect(func(_b: Node) -> void:
		Game.set_flag("life_step", "out")
		Game.set_objective(null)
		Game.goto_level(d.level, "start", 0.8))


static func _morning_lines(n: int) -> Array:
	match n:
		5:
			return [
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
		7:
			return [
				"narrator: Mist lifts from the river.",
				"elara/excited: Knate! Today is the Whispering Falls fishing contest. You and me.",
				"knate/grin: A contest? You do know I'm going to win.",
				"elara/laugh: You've caught exactly zero fish in your entire life.",
				"knate/annoyed: …I've watched you catch plenty. That's basically practice.",
				"elara/bliss: Then watch closely, Knate-from-nowhere. Loser cooks dinner!",
				"elara/worried: …Be kind to Brannoch if he's at the falls. His brother Rook took the castle road months ago and never came home.",
				"knate/thinking: The castle road. Draegon's castle?",
				"elara/default: Nobody says that name out loud. Come on — fish don't wait.",
			]
		20:
			return [
				"narrator: Two empty baskets wait beside the door.",
				"elara/happy: Harvest time! The bramble-berries are fat and ready in the maze.",
				"knate/default: The maze that keeps out deer. And boys from nowhere.",
				"elara/laugh: You remembered! This time you lead. If you get us lost, you carry the baskets.",
				"knate/determined: I won't get us lost. Probably.",
				"elara/thinking: …The Elder stopped me at the Three Statues last night. After I left the offering.",
				"elara/worried: He said: 'Your food is too good, child. Something on the other side has learned your name.'",
				"knate/worried: That doesn't sound like a joke.",
				"elara/laugh: He's a thousand years old — everything sounds like a prophecy. Baskets, Knate!",
			]
		50:
			return [
				"narrator: Morning light spills through the branches.",
				"elara/default: Knate… come for a walk with me? There's somewhere I want to go.",
				"knate/worried: Before breakfast? Where?",
				"elara/thinking: You'll see. Just follow me — for once.",
				"knate/happy: I always follow you.",
				"elara/flustered: I wore the scarf you put out for me. Wear the cloak?" if Game.flag("noticed_scarf") else "elara/flustered: …Wear the cloak. Wynne will want to see you in it.",
			]
	return []


static func _evening_lines(n: int) -> Array:
	match n:
		5:
			return [
				"narrator: Pip’s apples, sliced thin and tossed with fruit from the grove.",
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
		7:
			return [
				"narrator: Knate lost the contest. Badly. He insisted on watching the pan himself.",
				"knate/worried: It's… supposed to be that colour. Probably.",
				"elara/thinking: It's black, Knate.",
				"knate/annoyed: Your note didn't say when to stop cooking!" if Game.flag("noticed_letter") else "knate/annoyed: Crispy. It's crispy.",
				"narrator: Elara takes a bite. She chews for a long, long time.",
				"elara/laugh: Ha… hahaha! It's terrible! It's the worst fish in the whole Heartwood!",
				"knate/laugh: Then why are you still eating it?!",
				"elara/bliss: …Because you made it for me.",
				"knate/happy: …",
			]
		20:
			return [
				"narrator: The berry filling bubbles through the lattice as Elara cuts the tart.",
				"knate/thinking: Elara — that tune you always hum while you cook. What is it?",
				"elara/flustered: You noticed that? It's an old Tree-Folk song. My mother sang it to the seedlings.",
				"elara/default: It's about a tree that waits a hundred years for a bird to land on it. When the bird finally comes, it stays.",
				"knate/default: Teach me?",
				"narrator: She hums. He hums back, off-key. She laughs, and starts again — slower, just for him.",
				"elara/happy: Not bad. For a bird.",
				"knate/grin: Does that make you the tree?",
				"elara/flustered: E-eat your berries!",
			]
		50:
			return [
				"narrator: Rain on the roof. Mushroom broth on the fire. The vine bracelet warm on Knate's wrist.",
				"elara/default: Knate. Do you still look at the sky? For a way home?",
				"knate/thinking: …Every night, at first.",
				"knate/happy: Not anymore. I think I stopped the night you laughed at my fish.",
				"elara/bliss: …Good.",
				"narrator: In Knate's bag, the purple book lies very still. Its pages are still empty. For now.",
				"narrator: Far off, at the Three Statues, the prayer flowers close their petals one by one.",
			]
	return []


static func free_home(lvl: Level) -> void:
	lvl.set_exit("East", true, false)
	lvl.set_tint(DUSK_TINT if day() == 51 else MORNING_TINT, 0.01)
	if pending() and day() != LAST_DAY and not Game.flag("morning_%d" % day()):
		var today := day()
		lvl.player.global_position = lvl.marker("cook") + Vector2(40, 60)
		lvl.buddy.global_position = lvl.marker("cook") + Vector2(-90, 90)
		_reset_trail(lvl)
		lvl.camera.snap_to_target()
		await Director.begin(false)
		if today == 2:
			lvl.set_tint(Color(0.58,0.61,0.82),0.01)
			await Director.wait(0.25)
			lvl.set_tint(Color(1.0,0.77,0.55),2.4)
			await Director.pan(lvl.marker("gate"), 2.5, 0.87)
			lvl.set_tint(MORNING_TINT,3.2)
			await Director.pan(lvl.player.global_position,2.2,1.0)
		await day_card()
		if not is_instance_valid(lvl) or Game.level != lvl:
			return
		lvl.player.face(lvl.buddy)
		lvl.buddy.face(lvl.player)
		var opening := _home_lines(today)
		match today:
			3: opening = ["elara/happy: The bowls are upstairs in the kitchen. Will you set breakfast out in the garden?"]
			15: opening = opening.slice(0,3)
			30: opening = ["elara/default: There's one apple left from the market. Shall we split it?"]
			40: opening = ["elara/excited: Willowmere is celebrating tonight! Let's bring flowers from the bridge and cakes for everyone."]
		await Director.say(opening)
		if not is_instance_valid(lvl) or Game.level != lvl:
			return
		Game.set_flag("morning_%d" % today)
		await Director.end()
	_roam_goal()
	HomeLife.open(lvl)
	if day() == LAST_DAY:
		if Game.story_mode() and not Game.flag("morning_52"):
			await Director.begin(false)
			await day_card()
			await Director.pan(lvl.marker("door"),1.1)
			await Director.say(["elara/happy: Bring the bowls upstairs, would you? Tomorrow we can eat on our new bench.", "knate/grin: Only if you let me finish building it first."])
			Game.set_flag("morning_52")
			await Director.end()
	if free_time() and int(Game.flag("supper_intro", 0)) != day():
		Game.set_flag("supper_intro", day())
		var lines := ["elara/default: How about %s for dinner?" % Items.name_of(dinner()).to_lower()]
		lines.append("elara/happy: " + supper_hint())
		if not shopping().is_empty():
			lines.append("elara/default: We can leave what we find on the kitchen desk and come back for the rest.")
		await Director.say(lines)


static func _home_lines(today: int) -> Array:
	match today:
		1:
			return _free_intro_lines()
		2:
			return [
				"knate/default: I woke up before the birds. I kept listening for the rain.",
				"elara/default: Look down the hill. See the sky between the trees? That's water in the rice fields.",
				"elara/happy: Hollis and Wren need hands for planting today. Shall we go together?",
				"knate/default: I've never planted rice. Show me where to put my feet first.",
				"elara/laugh: Leave your boots here. And if we come back late, press that knot twice. It's your key too.",
			]
		3:
			return [
				"knate/default: I set out two bowls. Is this where you sit?",
				"elara/thinking: I used to eat standing up by the stove.",
				"elara/happy: Move over a little. I like the view from your side.",
			]
		10:
			return [
				"elara/happy: The farmers left us bread. They asked if the boy from the sky was still here.",
				"knate/grin: Did you tell them I have a name?",
				"elara/laugh: I did. They want Knate to help carry baskets next time.",
			]
		15:
			return [
				"elara/default: Today we're trying fish again. Take the pan off the fire when the skin turns gold.",
				"knate/thinking: And if it's already black?",
				"elara/shock: Knate!",
				"knate/grin: I'm kidding. Look. Gold on both sides.",
			]
		30:
			return [
				"knate/thinking: Grandfather had a scar here, across his thumb. He cut it peeling an apple for me.",
				"knate/worried: I keep trying to remember what he said before the portal closed. All I can see is his hand.",
				"elara/default: Tell me about the apple.",
				"knate/happy: He could take the whole peel off in one piece. Almost every time.",
			]
		40:
			return [
				"narrator: Knate hums the tune Elara taught him over the cherry pot.",
				"elara/shock: You got the last part right.",
				"knate/grin: It only took me twenty days.",
				"elara/bliss: My mother would have asked you to sing it again.",
			]
		51:
			return [
				"elara/thinking: If we put a bench under the tree, we could have breakfast out there.",
				"knate/happy: I'll ask Thorn for wood today.",
				"elara/laugh: Make it wide enough for two.",
				"knate/default: I was going to.",
			]
	return []


static func _free_intro_lines() -> Array:
	var lines := [
		"elara/default: Morning. The storm’s passed. I put breakfast out in the garden.",
		"knate/default: The pages are dry. I can still read every word he wrote.",
	]
	return lines + [
		"elara/default: So. You live here now. Come on, I'll show you my favourite view.",
		"knate/thinking: I could get used to that.",
	] if Game.story_mode() else lines + [
		"elara/default: So. You live here now. Nobody's going to tell you what to do with your day.",
		"knate/thinking: …Not even you?",
		"elara/laugh: Especially not me. Well — mostly not me.",
		"elara/happy: The notice board in Willowmere always has work. The farmers and gardeners need hands. The forest has things to find.",
	]


static func outing(lvl: Level) -> void:
	if lvl.level_id != info().level:
		return
	_quiet_level(lvl)
	if step() != "out":
		# Arrived some other way (e.g. Continue) — treat as on the outing.
		Game.set_flag("life_step", "out")
	Quests.complete("life_out")
	match day():
		5:
			await _market(lvl)
		7:
			await _fishing(lvl)
		20:
			await _harvest(lvl)
		50:
			await _walk(lvl)


# --- Market day in Willowmere (Knate leads) --------------------------
const ERRANDS := {
	"Villager6": "fern",
	"Villager1": "pip",
	"Villager9": "ysolde",
}


static func _market(lvl: Level) -> void:
	# The storm sends the party straight home. Give the original purse once
	# on the first actual visit, including if the player waited until Day 5.
	if not Game.flag("tour_market"):
		await Director.say(["elara/happy: Welcome to Willowmere Market! Here, take our purse. Twenty coins between us."])
		Game.set_flag("tour_market")
		Game.add_coins(20)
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
		if not is_instance_valid(lvl) or lvl != Game.level:
			return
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
	if id == "pip":
		await Director.begin(false)
		await Director.say(["knate/shock: Pip! Your apple basket is slipping!"])
		await timing(lvl, ["Catch the falling basket"])
		await Director.end()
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
				"narrator: Knate saves the apples. Mostly with his face.",
				"elara/laugh: My hero.",
				"knate/annoyed: …Thank you, Pip.",
				"villager: Ha! You'll make a fine Tree-Folk yet, lad. Here — the reddest ones are for her.",
			])
		"ysolde":
			await _say_as(npc.display_name, [
				"villager: There he is. Arms out, boy. Let's see if my measurements were right.",
				"narrator: Wynne shakes out a cloak of soft green leaf-silk, stitched with tiny silver vines.",
				"knate/shock: This is for me?",
				"villager: Elara asked for it the morning after you moved in. She chose the colour herself.",
				"elara/flustered: Wynne! You weren't supposed to tell him that!",
				"knate/happy: …Thank you. Both of you.",
			])
			Game.add_item("leaf_cloak")
	Audio.sfx("quest_new", -6.0)
	Quests.progress("life_errands")
	_guide_errand(lvl)


# --- Fishing contest at the Falls (Elara leads) ----------------------
static func contest_catch(delay: float) -> void:
	var fast := int(Game.flag("fast_bites", 0))
	if delay <= 0.4:
		fast += 1
		Game.set_flag("fast_bites", fast)
	UI.toast("Bite %.2f s   •   Quick hooks %d / 3" % [delay, fast])
	if fast == 3:
		Game.add_item("honey_cake")


static func _fishing(lvl: Level) -> void:
	lvl.set("_remarked", true)
	await Director.begin()
	await Director.say([
		"elara/excited: The rules: three fish. Whoever lands them first wins. Ready… go!",
		"knate/grin: I checked the bag. You still owe me a rod." if Game.flag("noticed_rod") else "knate/determined: I'm going to— hey, wait, you only brought ONE rod!",
		"elara/laugh: Did I? How careless of me. You can cheer.",
		"knate/annoyed: …Go Elara.",
		"knate/grin: I'll time you. Hook all three within 0.4 seconds of each bite and you get my honey cake.",
	])
	await Director.end()
	var landed := int(Quests.quests.get("life_fish", {}).get("progress", 0))
	for n in ["Spot1", "Spot2", "Spot3"]:
		var sp := lvl.world.get_node_or_null(n)
		if sp:
			sp.set("quest_id", "life_fish")
			sp.set("fish_left", 0 if landed > 0 else 1)
			landed -= 1
	Quests.start("life_fish", "The Fishing Contest", "Catch three fish at the Whispering Falls.", 3)
	_guide_fish(lvl)
	while not Quests.is_done("life_fish"):
		await Quests.quest_updated
		# Quest updates also fire when another scene starts its own objectives.
		if not is_instance_valid(lvl) or lvl != Game.level or not lvl.is_inside_tree() or day() != 7 or step() != "out":
			return
		_guide_fish(lvl)
	await Director.begin()
	await Director.pan(Vector2(2380, 420), 1.6)
	await Director.say([
		"knate/grin: Three quick hooks. Here. Your cake." if int(Game.flag("fast_bites",0)) == 3 else "knate/grin: At least I get to keep my cake.",
		"narrator: They sit on the warm stones by the waterfall, feet in the cold water.",
		"knate/thinking: Elara… how old are you, really? The Elder said Tree-Folk live a long time.",
		"elara/default: A hundred and seventy. Young, for us.",
		"knate/shock: A hundred and— I'm sixteen!",
		"elara/laugh: I know. You're a sapling.",
		"elara/worried: …It means one day you'll be old, and I'll still look like this. Tree-Folk think about that a lot.",
	])
	if Game.story_mode():
		var answer := await Director.say(["narrator: Elara trails her fingers through the water.", ["Make every day count", "Ask her to remember you", "Sit with her in silence"]])
		Game.set_flag("promised_days", answer == 0)
		if answer == 1:
			await Director.say(["knate/worried: Will you remember me?", "elara/default: I'll never be able to fish without hearing you complain."])
		elif answer == 2:
			await Director.pan(lvl.player.global_position, 1.6, 1.12)
			await Director.say(["narrator: They sit until the ripples disappear."])
	await Director.say([
		"knate/default: Then I'd better make every day count.",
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


# --- Harvest in the Bramble Maze (Knate leads) -----------------------
static func _harvest(lvl: Level) -> void:
	if not Quests.is_done("life_berries") and not Quests.is_active("life_berries"):
		Quests.start("life_berries", "The Harvest", "Pick six handfuls of cherries for the jam jar.", 6)
		await Director.begin()
		await Director.say([
			"elara/happy: Six handfuls for the jam jar. Lead the way, Sir Knate.",
			"knate/grin: Watch your step. I know a shortcut through your row.",
			"elara/shock: Through my row? You'd better mean around it."
		])
		await Director.end()
	if not Quests.is_done("life_berries"):
		await lvl.harvest_finished
	await Director.begin()
	await Director.say([
		"knate/default: Here. I saved this pair for you.",
		"narrator: Two dark cherries hang from a single stem. Elara twists one free and presses it into Knate's palm.",
		"knate/happy: I thought you wanted the biggest ones.",
		"elara/bliss: I do. But I like sharing them with you more." if int(Game.flag("closeness", 0)) >= 3 else "elara/happy: We used to split the first pair at home. It's good luck.",
		"knate/grin: Same time next week?",
		"elara/happy: Save me a pair."
	])
	await Director.end()
	await _go_home(lvl)


# --- Where they met — the Heartwood Clearing (Elara leads) -----------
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
	while is_instance_valid(lvl) and lvl == Game.level and (lvl.player == null or lvl.player.global_position.distance_to(spot) > 260.0 or Director.busy):
		await lvl.get_tree().create_timer(0.25, false).timeout
	if not is_instance_valid(lvl) or lvl != Game.level:
		return
	Quests.complete("life_walk")
	Game.set_objective(null)
	await Director.begin()
	var elara := lvl.buddy
	var knate := lvl.player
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
	])
	var knot := await Director.say(["elara/thinking: Which way shall I tie it?", ["A double knot", "A little bow"]])
	var vine := Sprite2D.new()
	vine.texture = load(Heartwood.ART + "vine_bracelet.png")
	lvl.world.add_child(vine)
	vine.z_index = 5
	vine.position = elara.global_position + Vector2(0,-80)
	var tie := vine.create_tween().set_parallel()
	tie.tween_property(vine,"position",knate.global_position + Vector2(-30,-80),0.9)
	tie.tween_property(vine,"rotation",TAU if knot == 0 else -PI,0.9)
	tie.tween_property(vine,"scale",Vector2.ONE*0.5,0.9)
	await tie.finished
	vine.queue_free()
	await Director.say([
		"narrator: She ties a thin green vine around his wrist. As they watch, a tiny white flower opens on it.",
		"elara/bliss: Tree-Folk give these to the people they want to keep. It'll bloom as long as I'm…",
		"elara/flustered: …As long as you're near home.",
		"knate/happy: Every day counts. I remember." if Game.flag("promised_days") else "knate/happy: I know where home is.",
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
		"knate/happy: …Nothing. Just a chill. Let's go home.",
	])
	await Director.end()
	await _go_home(lvl)


static func timing(lvl: Level, labels: Array) -> void:
	var meter = load("res://src/ui/story_meter.gd").new()
	lvl.add_child(meter)
	await meter.run(labels)

# New journeys follow the story calendar. Older free-play saves keep their clock.
const CHAPTERS := {
	1: "I   /   Somewhere to Belong", 5: "II   /   Ordinary Happiness",
	15: "III   /   A Place Called Home", 40: "IV   /   Things We Never Said",
	52: "V   /   An Evening Together"
}

static func day_card() -> void:
	var kicker := "Day %d" % day()
	if Game.story_mode():
		var part := 1
		for start in CHAPTERS:
			if day() >= start:
				part = start
		kicker = "%s     •     Day %d" % [CHAPTERS[part], day()]
	await UI.chapter_card(kicker, EVENTS[day()], 1.25)


static func next_scene() -> void:
	Game.set_flag("story_day_%d" % day())
	Game.set_flag("life_step", "rest")
	Game.set_objective(null)
	Game.set_flag("farm_minutes", 1080 if day() in OUTINGS or day() == 51 else (540 if day() in [1,2,3] else 780))
	_roam_goal()
	Game.goto_level("home", "cook", 0.85)


static func allow_passage(room: String, door: String, route: Array) -> bool:
	if route.size() != 2:
		return true
	var dest: String = route[0]
	if not ongoing() and not Game.flag("abducted") and room in Heartwood.ARRIVAL_ROUTE:
		return Heartwood.arrival_passage(room, dest)
	var wanted := ""
	if ongoing():
		if free_time() and (dest in Heartwood.MAPS or dest in ["living_room", "kitchen"]):
			return true
		UI.toast("Stay with the story. Follow the gold marker.")
		return false
	if Game.flag("abducted"):
		match room:
			"home": return false
			"village": return dest == "path"
			"path": return dest == "grounds"
			"grounds": return dest == "castle_front"
			"castle_front": return false
			"prison": return dest == "vault" and Game.flag("prison_escaped")
			"vault": return door == "North" and Game.flag("vault_open")
			"throne": return false
		if room in Heartwood.MAPS:
			wanted = "village"
	elif Heartwood.tour_on():
		wanted = Heartwood.next_stop().get("level","")
		if wanted == "home" and room == "village":
			return dest == "home"
	elif room in ["home", "falls", "maze", "clearing"]:
		return {"clearing":"falls","falls":"maze","maze":"forest_bridge","home":""}[room] == dest
	if wanted != "" and (room == wanted or dest != Heartwood._first_hop(room, wanted)):
		UI.toast("Follow the marker to " + Game.LEVEL_NAMES[wanted] + ".")
		return false
	return true


static func farewell(lvl: Level) -> void:
	await Director.begin()
	var seat := lvl.marker("table")
	await Director.pan(seat, 1.2, 1.05)
	await Director.say([
		"narrator: Two empty chairs. Yesterday they were planning tomorrow's breakfast.",
		"knate/worried: You said you liked the view from my side." if Game.flag("sat_together") else "knate/worried: I should have sat across from you."
	])
	var site := Vector2(3310,1850) if Game.flag("bench_hedge") else Vector2(1910,2150)
	await Director.pan(site, 1.4, 1.1)
	await Director.say([
		"knate/cry: We were supposed to finish it tomorrow.",
		"narrator: He touches the little flower at his wrist.",
		"knate/determined: I meant it, Elara. Every day." if Game.flag("promised_days") else "knate/determined: I still remember the tune."
	])
	await Director.end()
	Game.set_flag("glade_farewell")
	Game.set_objective(lvl.marker("gate"))
	Game.save_game()
