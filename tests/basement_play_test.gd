extends "res://tests/basement_tutorial_test.gd"
## Run with --headless --fixed-fps 60. Optional modes: death, skip, pursuit.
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
	seed(5213) # Include the opening guards in the repeatable encounter.
	Game.new_game(true,true,true)
	var ok := await _advance_until(func():return is_instance_valid(Game.level) and Game.level._story_active,600)
	_check(ok and Game.level._story_art.texture != null, "New Game opens the illustrated prologue")
	if not ok: return _finish()
	if "full" in OS.get_cmdline_user_args():
		for page in Game.level.STORY_PAGES.size():
			await _frames(8)
			Game.level._step_storyboard(1)
		ok = await _advance_until(func():return Game.level._charging,3200)
		_check(ok and Game.player.controls_enabled,"flight hands control to Knate")
		if not ok: return _finish()
	else:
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
	UI.toggle_story_map()
	UI.toggle_satchel()
	_check(not is_instance_valid(UI._story_map) and not is_instance_valid(UI._satchel), "exploration shortcuts disabled")
	_check(not UI.hud._corner.visible and not UI.hud._quest_box.visible and not UI.hud._hints.visible and not UI.hud._arrow.visible and lvl._defense_bar.visible, "combat HUD only")
	if "combo" in OS.get_cmdline_user_args():
		await _dash_combo()
		return _finish()
	var mode := "play"
	for arg in OS.get_cmdline_user_args():
		if arg in ["death","skip","pursuit"]:
			mode = arg
	if "full" in OS.get_cmdline_user_args():
		var lead: Enemy = get_tree().get_first_node_in_group("enemies")
		_check(is_instance_valid(lead) and lead.global_position.y < 8500, "opening vanguard continues from the chase")
	if mode == "death":
		lvl.charge = 0.999
		Game.player.die()
		await _frames(16)
		_check(not Quests.is_done("defend") and not Director.busy and lvl.charge < 1.0, "dead player cannot finish ritual")
		ok = await _advance_until(func():return not is_instance_valid(lvl) and is_instance_valid(Game.level) and Game.level._charging,1200)
		_check(ok and Game.level.charge < 0.05 and not Game.player.dead, "Knate retries at start of defense")
		return _finish()
	if mode != "play":
		lvl.charge = 0.995
		if mode == "pursuit":
			ok = await _advance_until(func():return is_instance_valid(lvl._captain),2200)
		else:
			for i in 1000:
				await get_tree().physics_frame
				if UI.dialogue._waiting:
					break
			ok = UI.dialogue._waiting
		_check(ok, "reached skip point")
		Input.action_press("skip")
		await _frames(75)
		Input.action_release("skip")
		_check(Game.transitioning, "holding skip starts level transition")
	else:
		await _fight()
		_check(lvl.charge >= 1.0 and not Game.player.dead and not lvl.king.dead, "normal charge completed with movement and melee")
		if lvl.charge < 1.0: return _finish()
	ok = await _advance_until(func():return Game.current_level_id == "clearing" and is_instance_valid(Game.player),4000)
	_check(ok and Game.flag("prologue_done") and not UI.hud._defending, "clearing reached with defense HUD restored")
	await _frames(3)
	_check(UI.hud._corner.visible and UI.hud._quest_box.visible and UI.hud._toast_box.visible, "exploration HUD restored")
	_finish()


func _fight() -> void:
	var hero := Game.player as Player
	var regular_only := true
	var last_push := false
	for i in 24000:
		await get_tree().physics_frame
		if not lvl._charging or hero.dead:
			break
		var nearest: Enemy
		var best := INF
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.dead: continue
			regular_only = regular_only and e.guard_role in ["knight","runner"] and not is_instance_valid(lvl._captain)
			last_push = last_push or lvl._last_push
			var dist: float = hero.global_position.distance_to(e.global_position)
			if dist < best:
				best = dist
				nearest = e
		_release()
		var p := hero.global_position
		var target := Vector2(1810,2020)
		if p.y > 2350:
			target = Vector2(1500,1980)
		elif nearest and best <= 405 and not (nearest.global_position.y > 2350 and p.y < 2180):
			target = nearest.global_position
		var d := target - p
		if d.length() > 128:
			if absf(d.x)>54: Input.action_press("move_right" if d.x>0 else "move_left")
			if absf(d.y)>54: Input.action_press("move_down" if d.y>0 else "move_up")
		if best<265 and i%7==0: Input.action_press("attack")
	_release()
	print("Defense end: ", lvl.charge, " king HP ",lvl.king.hp," Knate HP ",hero.hp)
	_check(regular_only and last_push, "only regular soldiers through the last push")


func _release() -> void:
	for action in ["move_up","move_down","move_left","move_right","attack"]:
		Input.action_release(action)

func _click(button: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = Vector2(600,450)
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(2)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await _frames(1)


func _dash_combo() -> void:
	var hero := Game.player as Player
	var guard := get_tree().get_first_node_in_group("enemies") as Enemy
	guard.scripted = true
	hero.face(Vector2.DOWN)
	guard.global_position = hero.global_position + Vector2.DOWN * 100
	var strikes: Array[int] = []
	hero.attacked.connect(func(index: int): strikes.append(index))
	await _click(MOUSE_BUTTON_LEFT)
	var contact := await _advance_until(func():return hero._hit_done, 35)
	_check(contact and strikes == [0], "left click swings the sword")
	_check(Audio._last_played.has("swing"), "attack sound is enabled in combat")
	var after_hit := guard.hp
	_check(after_hit < guard.max_hp, "opening swing damages a guard")
	await _click(MOUSE_BUTTON_RIGHT)
	_check(hero.state == Player.State.DASH, "right click cancels recovery into dash")
	_check(Audio._last_played.has("dash"), "dash sound is enabled in combat")
	await _click(MOUSE_BUTTON_LEFT)
	await _advance_until(func():return strikes.size() >= 2, 300)
	var passed := hero.global_position.y > guard.global_position.y and hero.facing.y < 0
	_check(strikes == [0,1] and hero._lunging, "attack buffered during dash continues with second stroke")
	await _click(MOUSE_BUTTON_LEFT)
	await _advance_until(func():return hero._hit_done, 80)
	_check(passed and guard.hp < after_hit, "return slash connects behind the dash")
	await _advance_until(func():return hero.state == Player.State.MOVE and hero._dash_cd <= 0, 400)
	_check(strikes == [0,1,2], "next click finishes with exactly one heavy swing")
	await _click(MOUSE_BUTTON_LEFT)
	await _advance_until(func():return hero._hit_done, 35)
	await _click(MOUSE_BUTTON_RIGHT)
	await _frames(12)
	await _click(MOUSE_BUTTON_LEFT)
	_check(strikes == [0,1,2,0,1] and hero._lunging, "late click just after dash still links")
	await _frames(50)
	await _click(MOUSE_BUTTON_RIGHT)
	await _frames(31)
	await _click(MOUSE_BUTTON_LEFT)
	_check(strikes.size() == 6 and strikes.back() == 0 and not hero._lunging, "expired dash returns to ordinary attack")
	await Director.begin(false)
	Audio._last_played.erase("swing")
	Audio._last_played.erase("dash")
	Audio.sfx("dash")
	Audio.sfx("swing")
	Audio.sfx_at("swing", hero.global_position)
	_check(hero.state == Player.State.MOVE and not hero._combo_buffer, "cutscene interrupts combat")
	_check(not Audio._last_played.has("swing") and not Audio._last_played.has("dash"), "cutscene suppresses action sounds")
	var silent := true
	for pool in [Audio._pool, Audio._pool_2d]:
		for sound in pool:
			if sound.playing and sound.stream.resource_path.get_file().get_basename() in Audio.COMBAT_CUES:
				silent = false
	_check(silent, "no combat sounds remain in either pool")
	await Director.end()
