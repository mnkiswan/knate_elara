extends Level
## Dungeon Crossroads — clear the Thornguard, then solve the crystal-pylon
## puzzle (push each pylon onto a rune plate) to open the way to the throne.

var door: Barrier
var plates: Array[PressurePlate] = []
var blocks: Array[PushBlock] = []
var _solved := false
var _hint_delay := 0.0
var _reset_it: Interactable


func _setup() -> void:
	door = Barrier.new()
	door.size = Vector2(380, 90)
	door.texture = load("res://assets/props/castle_door.png")
	door.tex_scale = Vector2(0.92, 0.75)
	door.tex_offset = Vector2(0, -150)
	door.open_style = "slide"
	door.position = marker("door")
	door.is_open = Game.flag("vault_open")
	world.add_child(door)
	for m in ["plate_a", "plate_b", "plate_c"]:
		var p := PressurePlate.new()
		p.position = marker(m)
		add_child(p)
		p.changed.connect(func(_on: bool) -> void: _check())
		plates.append(p)
	for m in ["block_a", "block_b", "block_c"]:
		var b := PushBlock.new()
		b.locked = true
		b.texture = load("res://assets/props/crystal_block.png")
		b.position = marker(m)
		world.add_child(b)
		b.set_physics_process(false) # Contact and timing are handled by the player's stance.
		blocks.append(b)
	var stone := Node2D.new()
	stone.position = marker("reset")
	var ss := Sprite2D.new()
	ss.texture = load("res://assets/props/reset_stone.png")
	ss.offset = Vector2(0, -80)
	ss.scale = Vector2(0.9, 0.9)
	stone.add_child(ss)
	var it := Interactable.new()
	it.prompt = "Reset the pylons"
	it.prompt_height = 180.0
	stone.add_child(it)
	it.interacted.connect(func(_b: Node) -> void: _reset())
	_reset_it = it
	var sb := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 34.0
	cs.shape = c
	sb.add_child(cs)
	stone.add_child(sb)
	world.add_child(stone)
	if Game.flag("vault_open"):
		_solved = true
		it.set_enabled(false)
		for i in 3:
			blocks[i].global_position = plates[i].global_position


func _start() -> void:
	if Game.story_mode():
		$Exits/North.target_level = "throne"
		$Exits/North.target_spawn = "start"
		if Game.flag("vault_open"):
			Game.set_objective(marker("exit"))
	if Game.flag("vault_open"):
		return
	if not Game.flag("vault_cleared"):
		await Director.begin()
		await Director.say([
			"guard: Intruder in the crossroads! Seal the throne doors!",
			"knate/determined: You'll have to get past me first!",
		])
		await Director.end()
		spawn("thornguard", marker("g1")).set("aggro_range", 2000.0)
		spawn("thornguard", marker("g2")).set("aggro_range", 2000.0)
		await await_clear()
		Game.set_flag("vault_cleared")
	if not Game.flag("vault_thorn"):
		await _thorn_arrives()
	await Director.begin()
	await Director.pan(marker("door") + Vector2(0, 600), 1.2)
	await Director.say([
		"knate/thinking: The throne door is sealed… and there are three empty rune plates on the floor.",
		"knate/thinking: Those crystal pylons look like they'd fit. If I push one onto each plate…",
	])
	await Director.end()
	Game.set_objective(marker("plate_b"))
	Quests.start("pylons", "The Rune Seal", "Push the three crystal pylons onto the glowing rune plates.", 3)
	for b in blocks:
		b.locked = false
	var stance := preload("res://src/world/crystal_push.gd").new()
	stance.plates = plates
	player.add_child(stance)
	UI.toast("Hold movement against a crystal to push it. Use the spiral stone to reset.", ThemeBuilder.GOLD)


## Thorn rises through the old roots under the castle (Tree-Folk can travel
## where the stone is old), then goes back to free Rook and the prisoners.
func _thorn_arrives() -> void:
	Game.set_flag("vault_thorn")
	await Director.begin()
	var pos := player.global_position + Vector2(-220, 80)
	Audio.sfx("summon", -4.0)
	Director.shake(0.4)
	FX.smoke(pos, Color(0.35, 0.55, 0.25, 0.95), 26, 1.1)
	var thorn := spawn("thorn_npc", pos) as NPC
	thorn.interact.set_enabled(false)
	thorn.face(player)
	player.face(thorn)
	await Director.wait(0.5)
	await Director.say([
		"knate/grin: You made it! I was starting to think I'd have to break you out.",
		"thorn: The patrol's still chasing my footprints. I left them going round in circles.",
		"knate/worried: There's a prisoner in the cells — Rook. Brannoch's brother. And others.",
		"thorn: Rook?! Brannoch's been lighting a candle for him every night. Leave them to me. I'll take them out the way I came.",
		"thorn: You go finish this. And Knate — bring her home.",
	])
	FX.smoke(thorn.global_position, Color(0.35, 0.55, 0.25, 0.95), 26, 1.1)
	Audio.sfx("unsummon", -4.0)
	thorn.queue_free()
	await Director.end()


func _process(delta: float) -> void:
	if _solved or _hint_delay < 0.0 or Director.busy or not Quests.is_active("pylons"):
		return
	_hint_delay += delta
	if _hint_delay >= 35.0:
		_hint_delay = -1.0
		UI.toast("Stuck? The spiral stone at the lower left resets all three pylons.", ThemeBuilder.GOLD)
		FX.ring(marker("reset"), 125, ThemeBuilder.GOLD)


func _check() -> void:
	_hint_delay = 0.0
	if _solved:
		return
	var n := 0
	for p in plates:
		if p.pressed:
			n += 1
	if Quests.is_active("pylons"):
		Quests.set_progress("pylons", n)
	if n >= 3:
		_solved = true
		for b in blocks:
			b.locked = true
		_reset_it.set_enabled(false)
		_open_door()


func _open_door() -> void:
	await Director.begin()
	await Director.pan(marker("door") + Vector2(0, 200), 1.0)
	Audio.sfx("magic_charge")
	for p in plates:
		FX.ring(p.global_position, 140.0, Color(0.7, 0.45, 1.0, 1.0), 0.6)
	await Director.wait(0.6)
	door.open()
	Director.shake(0.4)
	Game.set_flag("vault_open")
	Game.set_objective(marker("exit"))
	await Director.wait(1.0)
	await Director.say(["knate/determined: The throne room. Draegon's waiting for me."])
	await Director.end()
	Quests.set_text("rescue", "Confront Draegon, the Forest King.")


func _reset() -> void:
	_hint_delay = 0.0
	if _solved:
		return
	for b in blocks:
		FX.smoke(b.global_position, Color(0.6, 0.4, 1.0, 0.8), 10, 0.6)
		b.reset_to_origin()
		FX.smoke(b.global_position, Color(0.6, 0.4, 1.0, 0.8), 10, 0.6)
	Audio.sfx("magic_charge", -6.0)


## Developer shortcut used by automated tests.
func _debug_solve() -> void:
	for i in 3:
		blocks[i].global_position = plates[i].global_position
