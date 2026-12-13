extends Level

signal harvest_finished

## Each group is a patch of hedge with a reachable picking face.
const PATCHES := [
	[20, 6], [18, 19, 26], [24, 25], [10, 13, 16], [30, 32, 145],
	[148, 149, 154], [156, 162, 177], [166, 169, 170, 172],
	[94, 99, 92], [77, 78, 79], [47, 48, 72], [86, 90, 91],
	[109, 114, 104], [117, 118, 123], [143, 144], [124, 125],
	[129, 130, 131, 136, 133]
]
const HOLLOW := Vector2(1730, 1940)
var fruit: Array[BerryBush] = []
var quest := "berries"
var hint_time := 0.0
var autumn := false


func _setup() -> void:
	autumn = Life.active() and Life.day() == 3
	if autumn:
		quest = "life_berries"
	var crop := "%d/%d" % [Jobs.day(), Life.day()]
	if Game.flag("orchard_crop", "") != crop:
		Game.set_flag("orchard_crop", crop)
		Game.set_flag("orchard_seed", randi())
		Game.set_flag("orchard_picked", [])
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Game.flag("orchard_seed"))
	for patch in PATCHES:
		var hedge := world.get_node("Hedge%d" % patch[rng.randi_range(0, patch.size() - 1)]) as Sprite2D
		var key := str(hedge.name)
		if key in Game.flag("orchard_picked", []):
			continue
		var crop_node := BerryBush.new()
		hedge.add_child(crop_node)
		crop_node.harvested.connect(_picked.bind(key))
		fruit.append(crop_node)
	_honey_trail()
	# Colour-coded verges distinguish forks even when every hedge looks alike.
	for fork in [[Vector2(1110, 3370), "flower_pink"], [Vector2(2120, 2680), "flower_blue"],
			[Vector2(2190, 1500), "lavender"], [Vector2(2490, 1100), "flower_blue"],
			[Vector2(3230, 810), "flower_pink"], [Vector2(3570, 2760), "lavender"]]:
		for side in [-1, 1]:
			for i in 3:
				var p: Vector2 = fork[0] + Vector2(side * (163 + i * 31), 20 + sin(i * 3.9) * 35)
				Heartwood.decor(self, fork[1], p, 0.64 + i * 0.13, true, side == 1)


func _honey_trail() -> void:
	# Paired yellow blooms mark a side path to the beekeeper's hollow.
	var trail := [Vector2(885, 2680), Vector2(1110, 2425), Vector2(1310, 2175), Vector2(1530, 2050), HOLLOW]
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
	if autumn:
		await Life.outing(self)
		return
	if Quests.is_done(quest):
		set_exit("East", true)
		Heartwood.begin_tour()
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
			"elara/default: Six handfuls of cherries for dessert. And if you see yellow flowers in twos, follow them. The beekeeper leaves surprises."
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
	hint_time = 0.0
	Game.set_objective(null)
	Quests.progress(quest)
	var count := int(Quests.quests[quest].progress)
	if not autumn and Quests.is_done(quest):
		set_exit("East", true)
		Heartwood.begin_tour()
	Game.save_game()
	if autumn and Quests.is_done(quest):
		harvest_finished.emit()
		return
	if not buddy:
		return
	if count == 2 and not autumn:
		await _signal_chat()
	elif count == 3 and autumn:
		await _return_chat()
	elif count == 6 and not autumn:
		await Director.say([
			"elara/bliss: Six handfuls. You can let go of the basket now.",
			"knate/worried: Will there be a lot of people in Willowmere?",
			"elara/default: Quite a few. Want me to do the talking?",
			"knate/happy: Just until I know somebody.",
			"elara/happy: You know me.",
			"knate/happy: …I do, don't I?",
			"elara/default: Come on. East to the River Bridge. I'll show you the gardens first."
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
	if not autumn:
		match Life.day():
			0:
				await Director.say(["knate/thinking: Is this the row you planted?",
					"elara/happy: How did you know?",
					"knate/grin: All the gaps are exactly your size.",
					"elara/laugh: Turn sideways, Knate."])
			1:
				await Director.say(["elara/thinking: Should we take some back for the children?",
					"knate/happy: Two handfuls. One for them, one for you to eat on the way.",
					"elara/flustered: I did that once."])
			2:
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
				"elara/happy: It took me all summer to get that wrong."]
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
