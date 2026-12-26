extends Level

signal harvest_finished

const HOLLOW := Vector2(1975,2150)
var run := preload("res://src/levels/orchard_run.gd").new()
var fruit: Array[BerryBush] = []
var quest := "berries"
var hint_time := 0.0
var harvest_visit := false


func _setup() -> void:
	harvest_visit = Life.active() and Life.day() == 20
	if harvest_visit:
		quest = "life_berries"
	var crop := "%d/%d" % [Jobs.day(), Life.day()]
	if Game.flag("orchard_crop", "") != crop:
		Game.set_flag("orchard_crop", crop)
		Game.set_flag("orchard_seed", randi())
		Game.set_flag("orchard_picked", [])
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Game.flag("orchard_seed"))
	var hedges := world.get_children().filter(func(n): return n.is_in_group("orchard_hedges"))
	$Ground.add_child(run)
	run.setup(self,quest,hedges)
	# One ripe hedge in each populated patch, stable until the next harvest.
	var patches := {}
	for hedge in hedges:
		var cell := Vector2i((hedge.position-run.ORIGIN)/run.STEP)
		var patch := Vector2i(cell.x/3,cell.y/4)
		if not patches.has(patch): patches[patch] = []
		patches[patch].append(hedge)
	var index := 0
	for patch in patches.values():
		var hedge: Sprite2D = patch[rng.randi_range(0,patch.size()-1)]
		var key := "patch_%d" % index
		index += 1
		if key in Game.flag("orchard_picked",[]): continue
		var crop_node := BerryBush.new()
		hedge.add_child(crop_node)
		crop_node.harvested.connect(_picked.bind(key))
		fruit.append(crop_node)
	_honey_trail()
	_place_carvings()


# Each entry stands alone. The five stumps can be read in any order.
const CARVINGS := {
	"viper": [Vector2i(0,12), "Thicket Viper", Color("82d36a"),
		"The river took the low orchard last spring. We carried the hives uphill. A green viper came along in my boot.",
		"It bit me twice. The second time was my fault. I went back for the boot.",
		"knate/worried: Twice? I was going to step in after the first bite.",
		"elara/happy: So was the beekeeper."],
	"dart": [Vector2i(14,14), "Dart Viper", Color("ffce50"),
		"Little E. put a hive at either end of this row. By dusk a yellow streak had worn a line between them.",
		"When it lined up for another run, she stepped aside. Took us all evening to pick the splinters out of the hive.",
		"knate/thinking: The dent's still here. Right at knee height.",
		"elara/happy: You should've seen the look on that snake's face."],
	"stone": [Vector2i(12,0), "Stonescale Serpent", Color("74b6ff"),
		"The blue one struck the ground so hard the lids jumped clean off all five hives.",
		"For a few breaths it lay quite still. Long enough for me to get the lids back on. Four of them, anyway.",
		"knate/grin: What happened to the fifth?",
		"elara/laugh: You're standing on it. We needed a step."],
	"ember": [Vector2i(8,8), "Ember Adder", Color("ed6453"),
		"Little E. heard a scratching under the roots. She lifted the hive just as an Ember Adder burst through the soil.",
		"Now she walks the rows barefoot. Says the ground tells her first.",
		"knate/worried: Please tell me I can keep my boots on.",
		"elara/happy: Watch for the moving mound. When it stops, run."],
	"venom": [Vector2i(0,4), "Venom Spitter", Color("fa8ab9"),
		"The pink one spat once, twice, then three drops in a fan. A whole summer's clover went brown in three little circles.",
		"The bees kept clear of those purple pools. I wish my left foot had shown the same good sense.",
		"knate/thinking: How did he get home?",
		"elara/laugh: I borrowed a wheelbarrow. He held the honey."],
}


func _place_carvings() -> void:
	for key in CARVINGS:
		var entry: Array = CARVINGS[key]
		var stump := Sprite2D.new()
		stump.texture = preload("res://assets/levels/maze/props.png")
		stump.region_enabled = true
		stump.region_rect = Rect2(520,0,113,76)
		stump.offset.y = -32
		add_actor(stump, run.point(entry[0]) + Vector2(0,-32))
		var wax: Color = entry[2]
		stump.draw.connect(func():
			var at := Vector2(0,-53)
			stump.draw_circle(at, 13, Color("432633"), true, -1, true)
			stump.draw_circle(at, 11, wax, true, -1, true)
			stump.draw_polyline(PackedVector2Array([at+Vector2(-5,-5),at+Vector2(4,-5),at+Vector2(-4,5),at+Vector2(5,5)]),Color("482332"),3,true))
		var spot := Interactable.new()
		spot.name = "Carving_" + key
		spot.prompt_height = 125
		spot.radius = 140
		spot.prompt = ("Reread " if Game.flag("maze_read_"+key) else "Read ") + entry[1]
		spot.interacted.connect(_read_carving.bind(key,spot))
		stump.add_child(spot)


func _read_carving(by: Node, key: String, spot: Interactable) -> void:
	if Director.busy or by != player:
		return
	var entry: Array = CARVINGS[key]
	var first: bool = not Game.flag("maze_read_"+key)
	var lines := ["narrator: The beekeeper's carving  /  " + entry[1],
		"narrator: " + entry[3], "narrator: " + entry[4]]
	if first and buddy:
		lines.append_array(entry.slice(5))
	Audio.sfx("book")
	await Director.say(lines)
	Game.set_flag("maze_read_"+key)
	spot.prompt = "Reread " + entry[1]
	var count := 0
	for id in CARVINGS:
		if Game.flag("maze_read_"+id):
			count += 1
	if count == CARVINGS.size() and buddy and not Game.flag("maze_five_hives"):
		var ending := [
			"knate/thinking: Five carvings. Five hives. Elara... how many of them made it through the flood?",
			"elara/default: All five. But the bees flew back down to the old orchard every morning.",
			"elara/worried: I used to sit by the water and watch them looking for their trees.",
			"knate/default: So you planted your row.",
			"elara/happy: One cherry cutting every ten steps, from the river all the way up here.",
			"knate/happy: You grew them a way home."
		]
		if Game.flag("maze_call","") == "whistle":
			ending.append_array(["narrator: Knate whistles two notes. Elara answers before the second one can squeak.",
				"elara/happy: Works for you, too."])
		elif Game.flag("maze_call","") == "crown":
			ending.append_array(["knate/grin: A road fit for a queen.",
				"elara/laugh: Five queens, actually. One in each hive."])
		await Director.say(ending)
		Game.set_flag("maze_five_hives")
	if first:
		UI.toast("The beekeeper's carvings  %d / %d" % [count,CARVINGS.size()])
	Game.save_game()


func restore_journey(_pos: Dictionary) -> void:
	# A legacy save may put the party inside a newly planted hedge.
	for actor in [player,buddy]:
		if not actor: continue
		if actor.position.x < 660 and actor.position.y > 3380: continue
		if actor.position.x > 3670 and actor.position.y < 860: continue
		var safe := run.point(run.nearest(actor.position))
		if actor.test_move(actor.global_transform, Vector2.ZERO, null, 0.08, true):
			actor.position = safe
			actor.reset_physics_interpolation()
	if buddy: buddy.reset_trail()


func _honey_trail() -> void:
	# Paired yellow blooms mark a side path to the beekeeper's hollow.
	var trail := [Vector2(1175,2350), Vector2(1375,2350), Vector2(1580,2350), Vector2(1780,2350), HOLLOW]
	for p in trail:
		Heartwood.decor(self, "flower_yellow", p, 0.82, true)
		Heartwood.decor(self, "flower_yellow", p + Vector2(-44, 18), 0.55, true, true)
	Heartwood.critters(self, "bee", Rect2(HOLLOW - Vector2(175, 180), Vector2(350, 230)), 3)
	for i in 7:
		var at := HOLLOW + Vector2.from_angle(PI + i * PI / 6) * Vector2(150, 78)
		Heartwood.decor(self, "lavender" if i % 2 else "flower_pink", at, 0.85, true)
	var stump := Sprite2D.new()
	stump.texture = preload("res://assets/levels/maze/props.png")
	stump.region_enabled = true
	stump.region_rect = Rect2(520, 0, 113, 76)
	stump.scale = Vector2.ONE * 1.35
	add_actor(stump, HOLLOW)
	if Game.flag("maze_honey"):
		return
	var jar := Sprite2D.new()
	jar.texture = Items.icon("honey_jar")
	jar.scale = Vector2.ONE * 82 / jar.texture.get_width()
	add_actor(jar, HOLLOW + Vector2(0, 4))
	jar.offset.y = -63 / jar.scale.y
	var spot := Interactable.new()
	spot.prompt = "Read the honey jar"
	spot.one_shot = true
	spot.interacted.connect(func(_by):
		jar.queue_free()
		Game.add_item("honey_jar")
		Game.set_flag("maze_honey")
		Audio.sfx("pickup")
		Game.save_game()
		if buddy:
			await Director.say([
				"narrator: A label in tiny handwriting reads, “For whoever gets lost before lunch.”",
				"knate/grin: Does it count if we came here on purpose?",
				"elara/laugh: Knate, point to the entrance.",
				"knate/thinking: …Pass me the honey."
			])
		UI.toast("Found a jar of honey!"))
	add_actor(spot, HOLLOW)


func _start() -> void:
	if harvest_visit:
		await Life.outing(self)
		return
	if Quests.is_done(quest):
		set_exit("East", true, false)
		Game.set_objective(null)
		Heartwood.begin_tour()
		if Heartwood.tour_on() and not Game.flag("tour_flowers"):
			Quests.set_text("tour", "Find the northeast exit through the hedges to River Bridge.")
		return
	Quests.start(quest, "Dinner, Part Two", "Pick six handfuls of red cherries from the hedges.", 6)
	Quests.set_text(quest, "Pick six handfuls of red cherries from the hedges.")
	if not Game.flag("maze_intro") and buddy:
		Game.set_flag("maze_intro")
		await Director.begin()
		await Director.say([
			"knate/worried: You said there was a little hedge on the way to dinner.",
			"elara/happy: It was little when I planted it.",
			"knate/shock: You planted all this?",
			"elara/laugh: Just my row. We grew it to keep the deer out. Works on boys from nowhere, too.",
			"elara/default: Six handfuls for dessert. Follow the pairs of yellow flowers if you fancy a little honey, too.",
			"elara/happy: And look for the stumps with wax seals. The beekeeper carved a story into each one.",
			"knate/worried: That green snake just took the same three turns we did.",
			"elara/worried: Watch the soil. If it starts moving, the red one’s right under us. Those glowing flowers can shield us for a few seconds."
		])
		await Director.end()


func _process(delta: float) -> void:
	if Director.busy or not player or not Quests.is_active(quest):
		return
	hint_time += delta
	if hint_time < 12.0:
		return
	hint_time = 10.0
	var best := INF
	for bush in fruit:
		if bush.berries > 0:
			var d := player.global_position.distance_squared_to(bush.global_position)
			if d < best:
				best = d
				Game.set_objective(bush.global_position)


func _picked(key: String) -> void:
	var picked: Array = Game.flag("orchard_picked", []).duplicate()
	picked.append(key)
	Game.set_flag("orchard_picked", picked)
	if not Quests.is_active(quest):
		var chat_key := "maze_return_%d" % Life.day()
		var chat: bool = buddy != null and Life.resting() and not Game.flag(chat_key)
		if chat:
			Game.set_flag(chat_key)
		Game.save_game()
		if chat:
			await _return_chat()
		return
	run.harvest()
	hint_time = 0.0
	Game.set_objective(null)
	Quests.progress(quest)
	var count := int(Quests.quests[quest].progress)
	if not harvest_visit and Quests.is_done(quest):
		set_exit("East", true, false)
		Game.set_objective(null)
		Heartwood.begin_tour()
		if Heartwood.tour_on() and not Game.flag("tour_flowers"):
			Quests.set_text("tour", "Find the northeast exit through the hedges to River Bridge.")
	Game.save_game()
	if harvest_visit and Quests.is_done(quest):
		harvest_finished.emit()
		return
	if not buddy:
		return
	if count == 2 and not harvest_visit:
		await _signal_chat()
	elif count == 3 and harvest_visit:
		await _return_chat()
		FX.ring(player.global_position, 180, Color("ba95ff"), 0.8)
		var response := await Director.say(["narrator: A second set of footsteps stops just beyond the hedge.",
			["Call out", "Listen quietly"]])
		if response == 0:
			await Director.say(["knate/determined: Who's there?", "elara/worried: Stay beside me. I'll cover us."])
			for member in [player, buddy]:
				member.iframes = maxf(member.iframes, 7.0)
				FX.ring(member.position, 225, Color("ffd277"))
			UI.toast("Protected together for seven seconds")
		else:
			await Director.say(["elara/worried: Gone. Hear that rustling? The next ripe branch is that way."])
			hint_time = 12.0
	elif count == 6 and not harvest_visit:
		await Director.say([
			"elara/bliss: Six handfuls. You can let go of the basket now.",
			"knate/worried: Will there be a lot of people in Willowmere?",
			"elara/default: Quite a few. Want me to do the talking?",
			"knate/happy: Just until I know somebody.",
			"elara/happy: You know me.",
			"knate/happy: …I do, don't I?",
			"elara/default: The bridge is just past the hedges. Last time I tried the straight path, I ended up right back here."
		])
	Game.save_game()


func _signal_chat() -> void:
	await Director.begin()
	var choice := await Director.say([
		"knate/worried: Elara? When you went round that corner, I thought I'd lost you.",
		"elara/default: Oh. I thought you were right behind me.",
		"elara/thinking: Let's have a signal. Something I can answer even if I can't see you.",
		["Whistle two notes", "Call out “Your Majesty!”"]
	])
	Game.set_flag("maze_call", "whistle" if choice == 0 else "crown")
	if choice == 0:
		await Director.say([
			"narrator: Knate whistles twice. The second note comes out in a squeak.",
			"knate/annoyed: Hang on. I can do it properly.",
			"elara/happy: Don't. Every bird in here can do it properly.",
			"narrator: She whistles back, squeak and all."
		])
	else:
		await Director.say([
			"knate/grin: Your Majesty! Queen of the Brambles!",
			"elara/laugh: Yes, loyal subject?",
			"knate/happy: It works.",
			"elara/happy: Good. By royal decree, stay where I can see you."
		])
	await Director.end()


func _return_chat() -> void:
	var close := int(Game.flag("closeness", 0)) >= 3
	if not harvest_visit:
		match Life.day():
			# Early visits keep the original sequence of conversations.
			0, 1:
				await Director.say(["knate/thinking: Is this the row you planted?",
					"elara/happy: How did you know?",
					"knate/grin: All the gaps are exactly your size.",
					"elara/laugh: Turn sideways, Knate."])
			2:
				await Director.say(["elara/thinking: Should we take some back for the children?",
					"knate/happy: Two handfuls. One for them, one for you to eat on the way.",
					"elara/flustered: I did that once."])
			3:
				await Director.say(["knate/grin: First one to six gets out of washing up.",
					"elara/laugh: You've already got four in your pocket!",
					"knate/shock: How can you tell?",
					"elara/happy: Your pocket's turning red."])
			_:
				await Director.say(["elara/default: I used to come here when I wanted to be alone.",
					"knate/worried: Should I wait by the gate?",
					"elara/bliss: No. I like how quiet it is with you."] if close else [
					"elara/happy: I brought a spare basket this time.",
					"knate/grin: Good. I brought a spare appetite."])
		return
	var call_sign: String = Game.flag("maze_call", "")
	var lines := []
	match call_sign:
		"whistle":
			lines = ["narrator: Two notes drift over the hedge. The second one squeaks.",
				"knate/grin: You've been practising.",
				"elara/happy: It took me weeks to get that wrong."]
		"crown":
			lines = ["elara/happy: Your queen requests an audience.",
				"knate/grin: Has Her Majesty lost her way?",
				"elara/laugh: Her Majesty has lost the handle on this basket."]
		_:
			lines = ["elara/thinking: We've passed that hedge twice.",
				"knate/grin: The first time I was looking at the other side."]
	if close:
		lines.append_array(["knate/happy: Here. One handle each?",
			"elara/bliss: Yes. And let's take the long way home."])
	else:
		lines.append_array(["knate/default: You know, I can find my way home from here now.",
			"elara/happy: That's the first time you've called it home."])
	await Director.say(lines)
