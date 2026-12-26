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


func _release() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down", "attack"]:
		Input.action_release(a)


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
	ok = await _advance_until(func():return Game.level._escape_running,300)
	_check(ok,"new game starts basement lesson")
	if not ok: return _finish()
	lvl=Game.level
	Input.action_press("move_up")
	await _advance_until(func():return not lvl._run_pursuers.is_empty(),300)
	_release()
	await _retry_check("caught")
	await _run_chase()
	if not is_instance_valid(lvl._duelist): return _finish()
	_check(Game.save_game() and Game.continue_latest(),"save and continue the duel")
	var restored := await _advance_until(func():return not is_instance_valid(lvl) and is_instance_valid(Game.level) and is_instance_valid(Game.level._duelist),600)
	_check(restored,"continue restores the squire")
	if not restored: return _finish()
	lvl = Game.level
	Game.player.die()
	await _retry_check("player fell")
	await _run_chase()
	if not is_instance_valid(lvl._duelist): return _finish()
	for i in 900:
		await get_tree().physics_frame
		if lvl._charging: break
		_release()
		if i%15<3: Input.action_press("attack")
	_release()
	_check(lvl._charging and Quests.is_done("first_duel"),"real attacks defeat the squire and unlock defense")
	if not lvl._charging: return _finish()
	lvl.king.die()
	await _retry_check("Grandpa fell")
	await _run_chase()
	lvl._duelist.die()
	await _frames(5)
	lvl.charge=0.99
	var reached := await _advance_until(func():return Game.current_level_id=="clearing" and is_instance_valid(Game.level),3000)
	_check(reached and Game.flag("tutorial_complete") and not Game.flag("basement_training"),"portal ends tutorial and enters Heartwood")
	_finish()


func _retry_check(reason:String):
	var ok := await _advance_until(func():return is_instance_valid(Game.level) and not is_instance_valid(lvl) and Game.level._escape_running,900)
	_check(ok,reason+" restarts chase")
	lvl=Game.level
	_check(not lvl._crate_lane_open and lvl._run_pursuers.is_empty() and Game.player.hp==Game.player.max_hp and not Quests.is_active("defend"), "fresh tutorial state")


func _run_chase():
	var finished := false
	for i in 3600:
		await get_tree().physics_frame
		if UI.dialogue.get("_waiting"): UI.dialogue.advanced.emit()
		if not is_instance_valid(lvl): break
		if not lvl._escape_running:
			_release()
			if is_instance_valid(lvl._duelist):
				finished=true
				break
			continue
		_release()
		var p: Vector2 = Game.player.global_position
		var gx: float = lvl._escape_route_x(p.y - 160.0, true)
		Input.action_press("move_up")
		if gx - p.x > 30.0:
			Input.action_press("move_right")
		elif p.x - gx > 30.0:
			Input.action_press("move_left")
		if not lvl._crate_lane_open and p.y < 6700.0 and i % 12 < 3:
			Input.action_press("attack")
	_release()
	_check(finished,"steer past rubble, smash crates and meet the squire")


func _finish():
	printerr("TUTORIAL FAILURES ",fails)
	get_tree().quit(1 if fails else 0)
