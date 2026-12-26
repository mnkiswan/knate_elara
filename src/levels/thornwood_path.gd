extends Level
## Thornwood Path — Knate travels alone for the first time.
## Corvin, a Tree-Folk scout, waits at the fork with a warning and a flask of
## Elara's Sweet Fresh Water. Further east, a Thornguard patrol springs an
## ambush. A Heartwood Seed (+1 heart) rests at the shrine down the south-east trail.

const SCOUT_POS := Vector2(2330, 1235)
const AMBUSH_X := 3150.0
const AMBUSH_SPAWNS := [Vector2(3560, 1460), Vector2(2950, 1470)]
const SHRINE_POS := Vector2(4720, 3470)
const BLOSSOM_POS := Vector2(2760, 1300)

var _scout: NPC
var _ambush_started := false
var _ambushers: Array = []


func _setup() -> void:
	_scout = load("res://scenes/actors/villager_7.tscn").instantiate() as NPC
	_scout.display_name = "Corvin the Scout"
	_scout.custom_talk = true
	add_actor(_scout, SCOUT_POS)
	_scout.talked.connect(_on_scout)
	if not Game.flag("path_seed"):
		_place_seed()
	if not Game.flag("blossom_thornwood"):
		_place_blossom()


func _start() -> void:
	if Game.story_mode():
		Quests.set_text("rescue", "Speak with Corvin at the fork." if not Game.flag("path_scout") else "Follow the eastern road to Thornhold.")
	set_exit("East", true)
	if not Game.flag("path_intro"):
		Game.set_flag("path_intro")
		await Director.begin()
		await Director.say([
			"knate/determined: The castle road. Through the Thornwood, to Thornhold.",
			"knate/worried: …It's so quiet without her chattering.",
		])
		await Director.end()
		UI.toast("Tip: Dash (" + UI.key_label("dash") + ") through attacks — you're invulnerable mid-dash.", ThemeBuilder.GOLD)
	if not Game.flag("path_scout"):
		Game.set_objective(SCOUT_POS)


func _process(_d: float) -> void:
	if _ambush_started or player == null or Director.busy or Game.flag("path_ambush"):
		return
	if player.global_position.x > AMBUSH_X and player.global_position.y < 1700.0:
		_ambush_started = true
		_ambush()


# ----------------------------------------------------------------- scout
func _on_scout(_npc: NPC) -> void:
	UI.dialogue.name_override["villager"] = _scout.display_name
	if Game.flag("path_scout"):
		await Director.say([
			"villager: Keep to the road and keep your blade up. And the shrine's down the south-east trail, if you've the time.",
		])
		UI.dialogue.name_override.erase("villager")
		return
	await Director.begin()
	await Director.say([
		"villager: Knate! Thorn sent word through the roots. I've been scouting this road since dawn.",
		"villager: I was on watch the night they came for Elara. I saw the mist roll in over the glade… and I froze.",
		"villager: I'm sorry. I should have rung the bell.",
		"knate/worried: Nobody could have stopped them, Corvin. Not even me.",
		"villager: Then let me help now. Thornguards patrol this road. They've been seizing travellers for Draegon.",
		"villager: Everyone they catch ends up in Thornhold's dungeon. Walk east if you must, but don't let them surround you.",
		"villager: Here — Elara left this flask at my door last week. Said I looked thirsty.",
		"knate/happy: …That sounds like her.",
		"villager: One more thing. There's an old Tree-Folk shrine at the end of the south-east trail. Something still glows there.",
		"knate/determined: Thanks, Corvin. I'll bring her home.",
	])
	await Director.end()
	UI.dialogue.name_override.erase("villager")
	Game.set_flag("path_scout")
	Quests.set_text("rescue", "Follow the eastern road to Thornhold.")
	Game.add_item("water")
	Audio.sfx("pickup")
	# Thornwood Path is a rest point, so the flasks are usually full already.
	UI.toast("Sweet Fresh Water — flasks %d/%d" % [Game.item_count("water"), Game.flask_slots()], ThemeBuilder.LEAF)
	Game.set_objective((get_node("Exits/East") as Node2D).global_position)


# ---------------------------------------------------------------- ambush
func _ambush() -> void:
	await Director.begin(false)
	Audio.sfx("ambush")
	Director.shake(0.35)
	for point in AMBUSH_SPAWNS:
		var e := spawn("knight", point)
		e.set("aggro_range", 1600.0)
		e.set("drop_heart_chance", 0.5)
		FX.smoke(e.global_position, Color(0.3, 0.6, 0.3, 0.9), 22)
		_ambushers.append(e)
	await Director.emote(player, "!")
	await Director.say([
		"guard: There! The boy from the Tree-Folk glade. Take him alive — the King wants him!",
		"knate/angry: Corvin was right… Fine. Come and get me!" if Game.flag("path_scout") else "knate/angry: Fine. Come and get me!",
	])
	await Director.end()
	while _ambush_alive():
		await get_tree().create_timer(0.3, false).timeout
	Game.set_flag("path_ambush")
	Audio.sfx("quest_done", -4.0)
	UI.toast("Patrol defeated. The road east is clear… for now.", ThemeBuilder.GOLD)


func _ambush_alive() -> bool:
	for e in _ambushers:
		if is_instance_valid(e) and not e.get("dead"):
			return true
	return false


# --------------------------------------------------------------- blossom
## Elara plucks her own shoulder-blossoms and drops them as a trail.
## The trail continues into Episode II (the frozen blossom at the border).
func _place_blossom() -> void:
	var it := Interactable.new()
	it.prompt = "Pick up the blossom"
	it.prompt_height = 90.0
	it.position = BLOSSOM_POS
	world.add_child(it)
	FX.soul(BLOSSOM_POS + Vector2(0, -20), Color(1.0, 0.7, 0.85, 0.7))
	it.interacted.connect(func(_b: Node) -> void:
		it.set_enabled(false)
		Game.set_flag("blossom_thornwood")
		Audio.sfx("pickup")
		await Director.begin()
		await Director.say([
			"narrator: A small pink blossom lies crushed in the mud — the same kind that grows on Elara's shoulders.",
			"knate/shock: She picked this herself. She's leaving a trail.",
			"knate/determined: You're alive. Keep dropping them, Elara. I'll follow every one.",
		])
		await Director.end()
		it.queue_free())


# ---------------------------------------------------------------- shrine
func _place_seed() -> void:
	var p := Pickup.new()
	p.item = "heart_seed"
	p.texture = load("res://assets/ui/heart.png")
	p.tex_scale = 0.75
	p.magnet = false
	p.modulate = Color(1.0, 0.85, 0.35)
	p.position = SHRINE_POS
	world.add_child(p)
	FX.soul(SHRINE_POS + Vector2(0, -40), Color(1.0, 0.85, 0.4, 0.6))
	p.collected.connect(_on_seed)


func _on_seed(_item: String) -> void:
	Game.set_flag("path_seed")
	if player:
		player.max_hp += 2
		player.heal(player.max_hp)
	Audio.sfx("quest_done")
	Director.flash(Color(1.0, 0.9, 0.5), 0.3)
	UI.toast("Heartwood Seed! Your maximum health grows by one heart.", ThemeBuilder.GOLD)
