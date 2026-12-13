extends Node
## Exercise both episodes using disposable checkpoints.
##   godot --path . res://tests/flow_test.tscn -- out=<prefix>

var out := "user://flow"
var fails := 0


func _ready() -> void:
	if get_tree().current_scene == self:
		var d := Node.new()
		d.set_script(get_script())
		d.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child.call_deferred(d)
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	printerr(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _wait(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout


func _shot(tag: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, tag])


func _scene() -> String:
	return get_tree().current_scene.scene_file_path if get_tree().current_scene else ""



func _find_button(node: Node, text: String) -> Button:
	if node is Button and node.text == text and node.is_visible_in_tree():
		return node
	for c in node.get_children():
		var b := _find_button(c, text)
		if b:
			return b
	return null


func _run() -> void:
	var profile := "KnateFlowTest" + str(Time.get_ticks_usec())
	ProjectSettings.set_setting("application/config/custom_user_dir_name", profile)
	if not OS.get_user_data_dir().ends_with(profile):
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
	var main_scene: String = ProjectSettings.get_setting("application/run/main_scene")
	if get_tree().change_scene_to_file(main_scene) != OK:
		printerr("FAIL could not open configured main scene")
		get_tree().quit(1)
		return
	var deadline := Time.get_ticks_msec() + 20000
	while _scene() != "res://scenes/main/title.tscn" and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	if _scene() != "res://scenes/main/title.tscn":
		printerr("FAIL boot timed out")
		get_tree().quit(1)
		return
	await _wait(0.6)
	_check(get_viewport().gui_get_focus_owner() == get_tree().current_scene.get_node("%NewGame") and get_tree().current_scene.get_node("%Continue").disabled,
		"new profile starts on New Game with Continue disabled")
	_shot("title")
	get_tree().current_scene.get_node("%NewGame").pressed.emit()
	await _wait(2.0)
	_check(Game.prologue_continues and Game.current_level_id == "prologue", "New Game begins the full journey")
	await Game.goto_title()
	await _wait(1.0)
	get_tree().current_scene.get_node("%NewGame").pressed.emit()
	await _wait(0.3)
	var cancel := get_viewport().gui_get_focus_owner() as Button
	_check(cancel != null and cancel.text == "Cancel", "new journey defaults to preserving progress")
	cancel.pressed.emit()
	await _wait(0.3)
	for chapter in ["EpisodeOne", "EpisodeTwo"]:
		var card := get_tree().current_scene.get_node("%" + chapter) as Button
		card.pressed.emit()
		await _wait(3.0)
		var expected := "clearing" if chapter == "EpisodeOne" else "snow_valley"
		_check(is_instance_valid(Game.level) and Game.current_level_id == expected, chapter + " opens " + expected)
		Game.save_game()
		await Game.goto_title()
		await _wait(1.0)
		_check(_scene() == "res://scenes/main/title.tscn" and not UI.hud.visible, "return to title")
		card = get_tree().current_scene.get_node("%" + chapter)
		card.pressed.emit()
		await _wait(0.4)
		var resume := get_viewport().gui_get_focus_owner() as Button
		_check(resume != null and resume.text.begins_with("Continue"), "resume checkpoint offered")
		if resume and resume.text.begins_with("Continue"):
			resume.pressed.emit()
			await _wait(2.0)
			_check(is_instance_valid(Game.level) and Game.current_level_id == expected, "resume " + expected)
			await Game.goto_title()
			await _wait(1.0)
	var before := FileAccess.get_file_as_string(Game.SAVE_PATH)
	get_tree().current_scene.get_node("%Prologue").pressed.emit()
	await _wait(0.4)
	var begin := get_viewport().gui_get_focus_owner() as Button
	_check(begin != null and begin.text == "Begin a new journey", "Prologue with a checkpoint offers a new journey first")
	var replay := _find_button(get_tree().root, "Replay the Prologue only")
	_check(replay != null, "Prologue offers a replay that keeps saves")
	if replay:
		replay.pressed.emit()
	await _wait(3.0)
	_check(not Game.prologue_continues and Game.standalone_prologue and Game.current_level_id == "prologue" and is_instance_valid(Game.level), "Prologue button starts standalone opening")
	Game.save_game()
	await Game.goto_title()
	await _wait(1.0)
	_check(not Game.standalone_prologue and not before.is_empty() and FileAccess.get_file_as_string(Game.SAVE_PATH) == before, "standalone opening preserves Episode I checkpoint")
	get_tree().current_scene.get_node("%Prologue").pressed.emit()
	await _wait(0.4)
	begin = get_viewport().gui_get_focus_owner() as Button
	if begin:
		begin.pressed.emit()
	await _wait(3.0)
	_check(Game.prologue_continues and Game.current_level_id == "prologue" and is_instance_valid(Game.level), "new journey starts at the Prologue")
	Game.save_game()
	_check(FileAccess.get_file_as_string(Game.SAVE_PATH) == before, "Episode I checkpoint kept until the journey reaches the Heartwood")
	await Game.goto_title()
	await _wait(1.0)
	_check(not Game.prologue_continues, "leaving a journey clears its state")
	get_tree().current_scene.get_node("%Continue").pressed.emit()
	await _wait(1.2)
	Game.level._step_storyboard(1)
	await Game.goto_title()
	await _wait(1.0)
	get_tree().current_scene.get_node("%Continue").pressed.emit()
	await _wait(1.2)
	_check(Game.level._story_page == 1, "Continue restores the palace page")
	while Game.level._story_active:
		Game.level._step_storyboard(1)
	await _wait(3)
	var point: Vector2 = Game.player.global_position + Vector2(0, -150)
	Game.player.global_position = point
	await Game.goto_title()
	await _wait(1.0)
	get_tree().current_scene.get_node("%Continue").pressed.emit()
	await _wait(1.5)
	_check(Game.level._escape_running and Game.player.global_position.distance_to(point) < 1, "Continue resumes the live escape")
	await Game.goto_title()
	await _wait(1.0)
	Game._reset_progress()
	Game.set_flag("life_step", "rest")
	Game.set_flag("first_bed", "bench")
	Game.coins = 39
	Game.goto_level("kitchen")
	await _wait(2.0)
	Game.player.global_position = Vector2(960, 735)
	Game.player.face(Vector2.LEFT)
	Game.player.hp = 5
	await _wait(5.2)
	var saved := Game.latest_save()
	_check(saved.get("level") == "kitchen" and saved.get("position", {}).get("x") == 960, "autosave records the kitchen position")
	UI.open_pause()
	await _wait(0.2)
	var manual := _find_button(get_tree().root, "Save Game")
	_check(manual != null and get_viewport().get_visible_rect().encloses(manual.get_global_rect()), "manual save is accessible in pause menu")
	manual.pressed.emit()
	await _wait(0.2)
	_check(not get_tree().paused, "manual save returns to gameplay")
	Game.player.global_position = Vector2(980, 750)
	await Game.goto_title()
	await _wait(1.0)
	Game.coins = 0
	var latest := get_tree().current_scene.get_node("%Continue") as Button
	_check(not latest.disabled and latest.has_focus(), "Continue is focused on return")
	latest.pressed.emit()
	await _wait(2.0)
	_check(Game.current_level_id == "kitchen" and Game.player.global_position.distance_to(Vector2(980, 750)) < 1, "Continue restores exact position on exit")
	_check(Game.player.hp == 5 and Game.coins == 39 and Game.player.facing == Vector2.LEFT, "vitality, coins and facing restored")
	await Game.goto_title()
	await _wait(1.0)
	var legacy := FileAccess.open(Game.SAVE_PATH, FileAccess.WRITE)
	legacy.store_string(JSON.stringify({"level":"prologue", "spawn":"basement", "play_time":105}))
	legacy.close()
	_check(Game.save_summary().begins_with("Heartwood Clearing"), "old basement checkpoint shows Heartwood")
	_check(Game.load_game(), "load old basement checkpoint")
	await _wait(2.0)
	_check(Game.current_level_id == "clearing" and Game.next_spawn == "start" and Game.flag("prologue_done"), "old basement checkpoint enters Heartwood")
	printerr("FLOW TEST DONE fails=%d" % fails)
	get_tree().quit(fails)
