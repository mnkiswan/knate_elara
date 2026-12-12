extends Node
## The five snakes each do their own thing, and the Heartwood snake nests are
## optional fights that only start when the player disturbs them.
##   godot --headless --fixed-fps 60 --path . res://tests/snake_test.tscn

const KINDS := {
	"snake": "snake_basic", "snake_roamer": "snake_basic", "snake_ambush": "snake_ambush",
	"snake_speedy": "snake_speed", "snake_tank": "snake_tank", "snake_spitter": "snake_spitter",
}

var fails := 0


func _check(ok: bool, what: String) -> void:
	printerr(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _physics_process(_d: float) -> void:
	if Director.busy and Engine.get_physics_frames() % 8 == 0:
		var e := InputEventAction.new()
		e.action = "advance"
		e.pressed = true
		Input.parse_input_event(e)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _idle(limit := 1800) -> void:
	await _frames(10)
	var n := 0
	while (Director.busy or Game.transitioning) and n < limit:
		await get_tree().physics_frame
		n += 1


func _goto(id: String, spawn := "start") -> void:
	Game.current_level_id = ""
	Game.goto_level(id, spawn, 0.01)
	await _frames(20)
	while Game.transitioning or Game.level == null or Game.level.level_id != id:
		await get_tree().physics_frame
	await _idle()


func _nest() -> SnakeNest:
	for c in Game.level.world.get_children():
		if c is SnakeNest:
			return c
	return null


## Park the player (and send Elara home) so a snake can be watched alone.
func _arena() -> Player:
	var lvl: Level = Game.level
	if is_instance_valid(lvl.buddy):
		lvl.buddy.queue_free()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	var p := lvl.player
	p.max_hp = 999
	p.hp = 999
	p.global_position = Heartwood.snap(lvl, Vector2(2300, 1700), 40.0)
	await _frames(5)
	return p


## Spawn `kind` `dist` px from the player and watch it for up to `secs`.
## Returns how much damage the player took.
func _duel(kind: String, dist: float, secs: float, watch := Callable()) -> int:
	var p := await _arena()
	p.hp = 999
	p.iframes = 0.0
	var e: Enemy = Game.level.spawn(kind, Heartwood.snap(Game.level, p.global_position + Vector2(dist, 0), 30.0))
	var n := 0
	while n < int(secs * 60.0) and p.hp == 999:
		if watch.is_valid():
			watch.call(e)
		await get_tree().physics_frame
		n += 1
	var lost := 999 - p.hp
	if is_instance_valid(e):
		e.queue_free()
	await _frames(2)
	return lost


func _ready() -> void:
	if get_tree().current_scene == self:
		var d := Node.new()
		d.set_script(get_script())
		d.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child.call_deferred(d)
		return
	var profile := "KnateSnakeTest" + str(Time.get_ticks_usec())
	ProjectSettings.set_setting("application/config/custom_user_dir_name", profile)
	if not OS.get_user_data_dir().ends_with(profile):
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
	Game._reset_progress()
	for f in ["prologue_done", "clearing_intro", "falls_intro", "maze_intro"]:
		Game.set_flag(f)
	Heartwood.begin_tour()

	# Every snake scene has its own art with the full set of animations.
	for scene in KINDS:
		var s: Node = load("res://scenes/actors/%s.tscn" % scene).instantiate()
		var sf: SpriteFrames = (s.get_node("Sprite") as AnimatedSprite2D).sprite_frames
		var ok := str(sf.resource_path).contains(KINDS[scene])
		for a in ["idle", "run", "attack", "hurt", "death"]:
			ok = ok and sf.has_animation(a + "_left") and sf.has_animation(a + "_right")
		_check(ok, "%s uses %s art with idle/run/attack/hurt/death both ways" % [scene, KINDS[scene]])
		s.free()

	# Forest maps: a nest in each, reachable, and nobody attacks unless asked.
	var reach_tool = load("res://tests/tools/overview.gd").new()
	for id in Heartwood.NESTS:
		await _goto(id)
		var nest := _nest()
		var reach: Dictionary = reach_tool._flood(Game.level)
		var near := false
		if nest:
			var c := Vector2i((nest.global_position / 64.0).floor())
			for dx in range(-3, 4):
				for dy in range(-3, 4):
					near = near or reach.has(c + Vector2i(dx, dy))
		_check(nest != null and near, "%s has a snake nest you can walk to" % id)
		_check(Game.level.enemies_alive() == 0, "%s has no snakes until you disturb the nest" % id)

	await _goto("forest_bridge")
	# Thicket Viper: lunges and bites.
	_check(await _duel("snake_roamer", 160.0, 5.0) >= 1, "the green viper bites")
	# Ember Adder: hidden underground, then erupts under the player.
	var seen := {"hidden": false, "untouchable": false}
	var lost := await _duel("snake_ambush", 400.0, 8.0, func(e: SnakeAmbush) -> void:
		if e.phase == SnakeAmbush.P.UNDER and e.hidden_ambush:
			seen.hidden = true
			seen.untouchable = not e.hurtbox.monitorable and Combat.nearest_enemy_of(Game.player, 2000.0) != e)
	_check(seen.hidden and seen.untouchable, "the red adder burrows: no hurtbox, auto-aim can't see it")
	_check(lost >= 2, "the red adder erupts under the player for 2 (%d)" % lost)
	# Dart Viper: dashes down a marked lane.
	var dashed := {"lane": false, "dash": false}
	lost = await _duel("snake_speedy", 300.0, 8.0, func(e: SnakeSpeed) -> void:
		dashed.lane = dashed.lane or is_instance_valid(e._lane)
		dashed.dash = dashed.dash or e._dashing)
	_check(dashed.lane and dashed.dash and lost >= 1, "the yellow viper marks a lane and dashes through the player")
	# Stonescale: slam for 2, then it's exposed and takes +1.
	var slam := {"exposed": false}
	lost = await _duel("snake_tank", 150.0, 8.0, func(e: SnakeTank) -> void:
		slam.exposed = slam.exposed or e._exposed > 0.0)
	_check(lost >= 2, "the blue serpent's slam hits for 2 (%d)" % lost)
	var tank: SnakeTank = Game.level.spawn("snake_tank", Game.player.global_position + Vector2(600, 0))
	await _frames(2)
	tank._exposed = 1.0
	var h := Combat.Hit.new()
	h.damage = 2
	tank.take_hit(h)
	_check(tank.hp == tank.max_hp - 3, "after a slam the blue serpent takes +1 damage")
	tank.queue_free()
	# Venom Spitter: spits from range; missed globs pool into puddles.
	var pooled := {"blob": false, "puddle": false}
	lost = await _duel("snake_spitter", 420.0, 8.0, func(_e: Node) -> void:
		for c in Game.level.fx_layer.get_children():
			pooled.blob = pooled.blob or c is VenomBlob
		for c in Game.level.world.get_children():
			pooled.puddle = pooled.puddle or c is VenomPuddle)
	_check(pooled.blob and lost >= 1, "the pink spitter spits venom globs that hit")
	var pud := VenomPuddle.new()
	Game.level.add_actor(pud, Game.player.global_position)
	Game.player.iframes = 0.0
	await _frames(30)   # let the hit-stop from the last spit wear off
	Game.player.iframes = 0.0
	var before: int = Game.player.hp
	await _frames(60)
	_check(Game.player.hp < before, "standing in a venom puddle stings")
	# Death plays the snake's own death frames.
	var dying: Enemy = Game.level.spawn("snake_roamer", Game.player.global_position + Vector2(500, 0))
	await _frames(2)
	dying.die()
	await _frames(3)
	_check(dying.sprite.animation.begins_with("death_"), "snakes play their death animation")

	# A nest fight: only when disturbed, waves, a reward, and it rests.
	await _goto("forest_bank")
	Game.set_flag(Game.FLASK_SLOTS_FLAG, 2)
	Game.inventory[Game.FLASK_ITEM] = 0
	var nest := _nest()
	Game.player.max_hp = 999
	Game.player.hp = 999
	Game.player.global_position = nest.global_position + Vector2(0, 60)
	await _frames(2)
	nest._it.interact(Game.player)
	await _idle()
	var waves_seen := 0
	var most := 0
	var n := 0
	while nest.active and n < 60 * 90:
		if nest.wave > waves_seen and not nest.spawning:
			waves_seen = nest.wave
			var alive: int = Game.level.enemies_alive()
			most = alive
			for e in get_tree().get_nodes_in_group("enemies"):
				if not e.dead:
					e.die()
		await get_tree().physics_frame
		n += 1
	_check(waves_seen == 3, "the Riverbank nest sends three waves (%d)" % waves_seen)
	_check(most == 3, "the last wave has three snakes (%d)" % most)
	_check(int(Game.flag("nest_wins_forest_bank", 0)) == 1, "clearing the nest is remembered")
	_check(Game.item_count(Game.FLASK_ITEM) == 2, "clearing the nest refills the flasks")
	_check(not nest._it.enabled, "the nest rests after a win")
	await _goto("forest_bank")
	nest = _nest()
	_check(nest._it.enabled, "coming back, the nest can be fought again")

	printerr("SNAKE TEST: %s (%d failures)" % ["OK" if fails == 0 else "FAILED", fails])
	get_tree().quit(1 if fails > 0 else 0)
