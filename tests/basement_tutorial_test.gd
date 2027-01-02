extends Node
## Run with --headless --fixed-fps 60 res://tests/basement_tutorial_test.tscn
var fails := 0
var lvl: Node



func _check(ok: bool, what: String) -> void:
	printerr(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _advance_until(cond: Callable, limit: int) -> bool:
	for i in limit:
		await get_tree().physics_frame
		if UI.dialogue.get("_waiting"):
			UI.dialogue.advanced.emit()
		if cond.call():
			return true
	return false


func _ready() -> void:
	# Survive scene changes: run from a copy under the root.
	if get_tree().current_scene == self:
		var d := Node.new()
		d.set_script(get_script())
		d.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child.call_deferred(d)
		return
	var profile := "KnatePrologueTest" + str(Time.get_ticks_usec())
	ProjectSettings.set_setting("application/config/custom_user_dir_name", profile)
	if not OS.get_user_data_dir().ends_with(profile):
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
	await get_tree().process_frame
	Game.new_game(true,true,true)
	var ok := await _advance_until(func():return is_instance_valid(Game.level) and Game.level._story_active,600)
	_check(ok and Game.level._story_art.texture != null, "New Game opens the illustrated prologue")
	if not ok: return _finish()
	await _frames(90)
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = Game.level._story_skip.get_global_rect().get_center()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		get_viewport().push_input(click, true)
	_check(Game.level._story_skipped, "Skip intro button ends the story")
	ok = await _advance_until(func():return Game.level._charging,300)
	_check(ok and Game.player.controls_enabled,"skip starts real defense")
	if not ok: return _finish()
	_check(not Game.flag("basement_training") and not Quests.is_active("basement_escape") and not Quests.is_active("first_duel"),"no lessons or practice duel")
	_check(Game.flag("linear_forest"), "forest story stays linear")
	lvl = Game.level
	_check(Game.player.global_position.distance_to(Vector2(1810,5430)) < 2, "Knate starts on the medallion")
	await _frames(3)
	var guards := get_tree().get_nodes_in_group("enemies")
	var lanes := [Vector2(1470,10535), Vector2(1810,10535), Vector2(2150,10535)]
	for guard in guards:
		lanes.erase(guard.home)
	_check(guards.size() == 3 and lanes.is_empty(), "three distinct stair lanes")
	await _frames(310)
	_check(lvl._seal._medallion.visible and lvl._seal._medallion.global_position.distance_to(lvl.marker("start")) < 1.0, "ritual reaches the starting seal")
	_check(lvl._outside.playing, "battle outside is audible during defense")
	_check(guards[0].global_position.y < 5900, "first wave reaches Knate in five seconds")
	await _frames(260)
	for guard in guards:
		_check(guard.global_position.y < 5850, "guard reaches the chamber from the steps " + str(guard.global_position))
	_check(guards[0].global_position.y < 4800 and guards[2].global_position.y < 4800, "both flanks bypass an idle Knate")
	# Isolate the timing check from subsequent waves.
	lvl._spawn_t = 20.0
	for guard in get_tree().get_nodes_in_group("enemies"):
		if guard != guards[0]:
			guard.set_physics_process(false)
	# Let a real guard hit Aldric, including windup, strike and hurtbox checks.
	guards[0].global_position = lvl.king.global_position + Vector2(-126, -30)
	guards[0].chase_waypoints.clear()
	guards[0].velocity = Vector2.ZERO
	ok = await _advance_until(func():return lvl.king.hp < lvl.king.max_hp,180)
	_check(ok and not lvl._interrupted, "one real guard strike does not interrupt")
	if not ok: return _finish()
	for guard in get_tree().get_nodes_in_group("enemies"):
		guard.set_physics_process(false)
	var before: float = lvl.charge
	await _frames(138)
	lvl.king.take_hit(Combat.Hit.new())
	_check(not lvl._interrupted and lvl.charge > before, "second strike still allows casting")
	await _frames(138)
	lvl.king.take_hit(Combat.Hit.new())
	_check(lvl._interrupted, "three consecutive strikes interrupt")
	var paused_at: float = lvl.charge
	var wave: int = lvl._wave
	await _frames(38)
	_check(lvl.charge == paused_at and lvl._wave == wave and lvl._seal.power == 0.0, "charge, magic and reinforcements stopped")
	_check(lvl._reader.height == 0.0 and lvl._reader.pose_index == 3, "interrupted king rests on the floor")
	_check(lvl._reader.interrupted and lvl.king.sprite.visible and lvl._defense_bar.hp == lvl.king.hp, "stagger and health display")
	var survivors: int = lvl.enemies_alive()
	_check(Game.save_game() and Game.continue_latest(), "save during interruption")
	ok = await _advance_until(func():return not is_instance_valid(lvl) and is_instance_valid(Game.level) and Game.level._charging,600)
	if not ok:
		_check(false, "reload interrupted defense")
		return _finish()
	lvl = Game.level
	_check(lvl._interrupted and lvl.enemies_alive() == survivors, "restore attackers")
	for guard in get_tree().get_nodes_in_group("enemies"):
		guard.set_physics_process(false)
	await _frames(125)
	lvl.king.take_hit(Combat.Hit.new())
	await _frames(160)
	_check(lvl._interrupted and is_equal_approx(lvl.charge, paused_at), "another hit restarts recovery")
	await _frames(135)
	_check(lvl.enemies_alive() > 0 and not lvl._interrupted and lvl.charge > paused_at and lvl._seal.power >= 0.45, "four safe seconds resume casting with living guards")
	lvl.king.take_hit(Combat.Hit.new())
	await _frames(245)
	_check(lvl._hits == 0, "old hits expire")
	# Verify the actual soldier animation tracks and physics, not just HP changes.
	var victim: Enemy = get_tree().get_first_node_in_group("enemies")
	victim.global_position = Vector2(1810, 5200)
	victim.set_physics_process(true)
	var hit := Combat.Hit.new()
	hit.source = lvl.player
	hit.direction = Vector2.RIGHT
	victim.take_hit(hit)
	_check(victim.sprite.animation == &"hurt_guard", "directional hurt pose")
	await _frames(10)
	_check(victim.global_position.x > 1840, "light hit pushes the soldier away")
	hit.heavy = true
	hit.damage = 30
	victim.take_hit(hit)
	await _frames(42)
	_check(is_instance_valid(victim) and victim.dead and victim.sprite.animation == &"death_right" and victim.sprite.frame >= 5, "soldier plays the full fall before fading")
	await _frames(85)
	_check(not is_instance_valid(victim), "fallen guard fades after landing")
	lvl.charge = 0.25
	var saved_wave: int = lvl._wave
	var count_before_save: int = lvl.enemies_alive()
	var next_wave: float = lvl._spawn_t
	_check(Game.save_game() and Game.continue_latest(), "save and continue defense")
	ok = await _advance_until(func():return not is_instance_valid(lvl) and is_instance_valid(Game.level) and Game.level._charging,600)
	_check(ok and Game.level.charge >= 0.25,"restore portal progress")
	if not ok: return _finish()
	lvl = Game.level
	_check(lvl.enemies_alive() == count_before_save and lvl._wave == saved_wave and absf(lvl._spawn_t-next_wave)<0.08, "active formation and spawn timer survive continue")
	lvl.king.die()
	await _frames(5)
	ok = await _advance_until(func():return lvl._charging and not lvl.king.dead,300)
	_check(ok and lvl.charge < 0.1, "Grandpa falling restarts defense")
	_check(lvl.camera.follow and not lvl.world.has_node("FallenKing") and Game.player.controls_enabled and not Game.player.invulnerable, "retry clears the fall and restores camera and controls")
	Game.respawn()
	ok = await _advance_until(func():return not is_instance_valid(lvl) and is_instance_valid(Game.level) and Game.level._charging,600)
	_check(ok, "respawn goes directly to defense")
	if not ok: return _finish()
	lvl = Game.level
	for stage in 3:
		lvl.charge = (stage + 1) * 0.25 - 0.0004
		await _frames(5)
		_check(lvl._charging and lvl._seal.circles_lit() == stage + 1, "circle %d lit without opening portal" % (stage + 1))
	Game.player.global_position = Vector2(2030, 5560)
	var before_patrol: int = lvl.enemies_alive()
	lvl.charge = 1.0 - 4.31 / lvl.CHARGE_TIME
	await _frames(5)
	_check(lvl.enemies_alive() == mini(before_patrol + 2, 6), "last patrol enters once within the six-guard cap")
	lvl.charge = 0.99
	_check(lvl._guard_limit() == 6, "last push adds a sixth attacker")
	ok = await _advance_until(func():return lvl._finishing, 120)
	_check(ok and lvl.enemies_alive() > 0, "soldiers present at the final blow")
	var last_foot: Vector2 = Game.player.global_position
	ok = await _advance_until(func():return lvl.king.hp == 1 and is_instance_valid(lvl._defense_bar) and lvl._defense_bar.sacrifice,1100)
	_check(ok and not lvl.king.dead and Director.busy, "completed spell leaves one HP without triggering retry")
	if not ok: return _finish()
	ok = await _advance_until(func():return lvl._reader.pose_index == 5 and lvl._reader.height == 0.0,240)
	_check(ok and Game.player.global_position == last_foot, "King lands before Knate starts running")
	_check(lvl.enemies_alive() == 0 and Game.player.global_position == last_foot, "blast kills guards while Knate holds the last combat position")
	var continuous_run := true
	var strides := 0
	for frame in 480:
		await get_tree().physics_frame
		var foot: Vector2 = Game.player.global_position
		continuous_run = continuous_run and foot.distance_to(last_foot) < 16.0
		if Game.player.sprite.animation.begins_with("run_"):
			strides += 1
		last_foot = foot
		if foot.distance_to(lvl.king.global_position) < 190: break
	_check(continuous_run and strides > 200 and last_foot.distance_to(lvl.king.global_position) < 200, "Knate runs continuously around the stone to Grandpa")
	ok = await _advance_until(func():return lvl.world.has_node("LastPromise") and lvl.world.get_node("LastPromise").frame == 1,360)
	_check(ok and not Game.player.visible, "Knate cradles Grandpa without overlapping gameplay sprites")
	ok = await _advance_until(func():return UI.dialogue._waiting,180)
	_check(ok and UI.dialogue._narration.visible and not UI.dialogue._portraits.visible and not UI.dialogue._panel.visible, "farewell has subtitles without portraits or dialogue panel")
	_check(lvl.camera.zoom.x < 1.5, "farewell keeps the chamber in shot")
	ok = await _advance_until(func():return lvl.world.has_node("HeartwoodWell"),900)
	if not ok:
		_check(false, "well created")
		return _finish()
	var well = lvl.world.get_node("HeartwoodWell")
	var stone = lvl.world.get_node("RitualPedestal")
	_check(well.global_position.is_equal_approx(stone.global_position), "well uses pedestal footprint")
	await _frames(130)
	_check(stone.visible and stone.global_position.y > well.global_position.y and well.opening == 0.0, "stone sinks before portal opens")
	ok = await _advance_until(func():return lvl.enemies_alive() == 15,1200)
	_check(not stone.visible and well.opening == 1.0, "well fully opens after stone disappears")
	_check(ok, "the full column arrives")
	_check(is_instance_valid(lvl._captain) and lvl._captain.animation == &"sprint" and lvl._captain.sprite_frames.get_frame_count(&"sprint") == 8, "captain leads the stair rush")
	_check(UI.dialogue._portrait("traitor","default") is AtlasTexture, "captain has a matching portrait")
	var last_y: float = lvl._captain.global_position.y
	var continuous := true
	var cuts := 0
	var saw_face := false
	for i in 330:
		await get_tree().physics_frame
		saw_face = saw_face or (lvl._captain.animation == &"pursuit" and not lvl.camera.ignore_rotation)
		var y: float = lvl._captain.global_position.y
		if last_y - y > 18:
			cuts += 1
		continuous = continuous and y < last_y and lvl.camera.is_current()
		last_y = y
	_check(continuous and cuts == 2 and saw_face and lvl.camera.ignore_rotation and last_y < 3900, "captain leads from the stairs through the reverse shot and into the ring")
	ok = await _advance_until(func():return Game.player.visible and Game.player.sprite.material is ShaderMaterial and Game.player.sprite.material.shader == preload("res://shaders/portal_crossing.gdshader"),1500)
	_check(ok and lvl.world.get_node("LastPromise").frame == 3, "Grandpa stays behind as Knate crosses")
	ok = await _advance_until(func():return lvl._captain.animation == &"slash",135)
	_check(ok and Game.player.visible and lvl._captain.global_position.distance_to(well.global_position) < 210,"captain lunges at the lip while Knate escapes")
	ok = await _advance_until(func():return not Game.player.visible,240)
	_check(ok and absf(Game.player.global_position.x-well.global_position.x) < 8 and Game.player.global_position.y > well.global_position.y, "Knate falls through center of well")
	var column := get_tree().get_nodes_in_group("enemies")
	await _frames(48)
	_check(well.opening == 1.0 and well.wave_radius > 1000.0, "impact travels out of the open well")
	_check(lvl._captain.global_position.distance_to(well.global_position) > 290, "blast drives captain back")
	var airborne := 0
	for guard in column:
		if guard.visible and absf(guard.rotation) > 0.2 and guard.shadow.global_position.y > guard.global_position.y + 55.0:
			airborne += 1
	_check(airborne >= 10, "the wave lifts multiple ranks off their shadows")
	await _frames(78)
	var swept := 0
	for guard in column:
		if is_instance_valid(guard) and not guard.visible and guard.global_position.distance_to(well.global_position) > 2000.0:
			swept += 1
	_check(swept == 15 and well.opening == 1.0 and well.socket == 1.0, "all 15 attackers fly clear and the portal stays open")
	ok = await _advance_until(func():return Game.current_level_id == "clearing",3000)
	_check(ok and Game.flag("prologue_done"),"portal enters Heartwood")
	_finish()


func _finish():
	printerr("BASEMENT FAILURES ",fails)
	get_tree().quit(1 if fails else 0)
