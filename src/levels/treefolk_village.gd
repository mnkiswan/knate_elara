extends Level
## Willowmere Market — the Tree-Folk village. Meet Elder Willowbark and Thorn.


func _setup() -> void:
	if not Game.flag("met_elder") and not Game.flag("abducted") and not Life.active():
		# An Episode I save from before the tour: walk the tour instead.
		Heartwood.begin_tour()
	if true:
		# The Elder lives under his tree in the Crossroads garden and Thorn with
		# his animals; the market belongs to its nine merchants.
		for n in ["World/Elder", "World/Thorn"]:
			var node := get_node_or_null(n)
			if node:
				node.free()
	if Game.flag("abducted"):
		$Exits/South.target_level = "path"
		$Exits/South.target_spawn = "start"
	var elder := get_node_or_null("World/Elder") as NPC
	var thorn := get_node_or_null("World/Thorn") as NPC
	if elder:
		elder.talked.connect(_on_elder)
	if thorn:
		thorn.talked.connect(_on_thorn)
	if Game.flag("met_elder"):
		_guide_exit()


func _guide_exit() -> void:
	var south := $Exits/South
	var route: Array = Game.map_connections.route("village", "South", south.target_level, south.target_spawn)
	var linked := route.size() == 2 and Game.LEVELS.has(route[0])
	set_exit("South", linked)
	if not linked:
		south.locked_message = ""
		set_exit("Trail12_1", true)


func _start() -> void:
	if Life.active():
		await Life.outing(self)
		return
	if Game.flag("abducted"):
		if Game.story_mode():
			Quests.set_text("rescue","Take the south road to Thornhold.")
			Game.set_objective($Exits/South.global_position)
		return
	if Game.flag("tour_started"):
		await Heartwood.market(self)
		return
	Quests.complete("market")
	if not Game.flag("village_intro"):
		Game.set_flag("village_intro")
		await Director.begin()
		await Director.pan(Vector2(1650, 1500), 2.2, 0.8)
		await Director.say([
			"knate/shock: People living inside the trees… with shops…",
			"elara/happy: Welcome to Willowmere! The Tree-Folk are a little shy around strangers.",
			"elara/default: Let's see Elder Willowbark first. He knows everything — even things that haven't happened yet.",
		])
		await Director.end()
		Quests.start("elder", "The Elder", "Speak with Elder Willowbark by the great tree.")
	if not Game.flag("met_elder"):
		Game.set_objective(marker("elder"))


func _on_elder(npc: NPC) -> void:
	if Game.flag("met_elder"):
		await Director.say([
			"elder: The book will speak when it is ready, child. Until then — eat, rest, live.",
		])
		return
	await Director.begin()
	await Director.say([
		"elder: So. The stars did not lie. A child fell from a wound in the sky.",
		"knate/worried: You… knew I'd come?",
		"elder: I knew [i]something[/i] would. Show me what you carry.",
		"narrator: Knate hands him the purple book. The Elder's fingers tremble on the cover.",
		"elder: The Grimoire of the Dead. In the old tongue — the Necronomicum Veridis.",
		"elder: Its pages are empty because they have not yet met the dead they belong to.",
		"elder: One day, the souls of fallen warriors will write themselves here — and answer to your call.",
		"knate/shock: My grandfather said the book chose its keeper.",
		"elder: Then it has chosen. Keep it close. Keep it secret. And Knate…",
		"elder: …whatever world you came from, the Tree-Folk welcome you. You are home, if you wish it.",
		"knate/cry: …Thank you.",
		"elara/bliss: See? I told you nobody here bites. Well. Except the snakes.",
		"narrator: On the way out, Elara stops at three mossy statues by the great tree — Water, Forest and Land.",
		"elara/default: For the ones who came before. Every Tree-Folk leaves something. I leave a little of whatever I cooked.",
		"narrator: She sets down a honey cake. The candle beside it gutters, though there is no wind.",
		"knate/thinking: …Do they ever eat it?",
		"elara/laugh: Of course not, silly. The dead don't eat. They just like to be remembered.",
	])
	await Director.end()
	Game.set_flag("met_elder")
	Quests.complete("elder")
	_guide_exit()
	Quests.start("home", "Home", "Leave the market to the north. Follow the trail north again, then west to Elara's glade." if not $Exits/South.enabled else "Go to Elara's home.")


func _on_thorn(npc: NPC) -> void:
	if Game.flag("met_thorn"):
		await Director.say(["thorn: Go on, she's waiting to cook for you. Lucky! She never cooks for [i]me[/i]."])
		return
	Game.set_flag("met_thorn")
	await Director.say([
		"thorn: Elara! Who's the purple boy?",
		"elara/happy: Thorn! This is Knate. He fell out of the sky.",
		"thorn: Ha! Sure he did. — Wait, you're serious?",
		"knate/default: Apparently I'm very serious.",
		"thorn: Well, any friend of Elara's is a friend of mine. If anyone gives you trouble, I know every root in this forest.",
	])
