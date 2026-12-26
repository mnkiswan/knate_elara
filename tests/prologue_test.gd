extends Node
## Opening story: storybook pages, the basement chase (including being caught),
## the portal and Part Five in the Heartwood.
##   godot --headless --fixed-fps 60 --path . res://tests/prologue_test.tscn
## Add "-- standalone" for the replay-only opening, "-- journey" for the
## Prologue button's run that carries on into Episode I.

var fails := 0
var lvl: Node
## "journey": the Prologue button's full run, which carries on into Episode I.
var journey := false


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
	var args := OS.get_cmdline_user_args()
	journey = "journey" in args
	var standalone := journey or "standalone" in args
	Game.new_game(standalone, journey)
	if not standalone:
		await _test_heartwood()
		return
	var ok := await _advance_until(func() -> bool: return Game.current_level_id == "prologue" and is_instance_valid(Game.level) and Game.level.get("_story_active"), 600)
	_check(ok, "new game opens the storybook")
	if not ok:
		return _finish()
	lvl = Game.level
	var pages: Array = lvl.STORY_PAGES
	_check(pages.size() >= 10, "the storybook tells Parts One to Three (%d pages)" % pages.size())
	var titles := {}
	for i in pages.size():
		titles[lvl._story_heading.text] = true
		_check(lvl._story_caption.text == pages[i][1], "page %d shows its words" % (i + 1))
		if pages[i][0] == 3:
			_check(lvl.get("_siege_db") > -30.0, "the palace fight is heard from the night page")
		await _frames(4)
		lvl._step_storyboard(1)
	_check(titles.size() == 3, "headings name all three parts")
	ok = await _advance_until(func() -> bool: return lvl.get("_escape_running"), 900)
	_check(ok, "the chase hands control to the player")
	# Run a little, then stand still: the soldiers must catch up.
	Input.action_press("move_up")
	ok = await _advance_until(func() -> bool: return not lvl.get("_run_pursuers").is_empty(), 400)
	_check(ok, "soldiers give chase")
	_check(lvl.get("_run_pursuers").any(func(g) -> bool: return g.display_name == "Traitor Squire"), "a squire runs with the knights")
	_release()
	ok = await _advance_until(func() -> bool: return lvl.times_caught > 0, 600)
	_check(ok, "standing still gets Knate caught")
	await _advance_until(func() -> bool: return lvl.get("_escape_running"), 200)
	var caught_before: int = lvl.times_caught
	# Now run properly to the chamber.
	var finished := false
	for i in 3600:
		await get_tree().physics_frame
		if UI.dialogue.get("_waiting"):
			UI.dialogue.advanced.emit()
		if not lvl.get("_escape_running"):
			if lvl.get("_charging"):
				finished = true
				break
			_release()
			continue
		_release()
		var p: Vector2 = Game.player.global_position
		var gx: float = lvl._escape_route_x(p.y - 160.0, true)
		Input.action_press("move_up")
		if gx - p.x > 30.0:
			Input.action_press("move_right")
		elif p.x - gx > 30.0:
			Input.action_press("move_left")
		if not lvl.get("_crate_lane_open") and p.y < 6700.0 and i % 12 < 3:
			Input.action_press("attack")
	_release()
	_check(finished, "Knate reaches the stone and the defense begins")
	_check(lvl.times_caught == caught_before, "a steady run is not caught (caught %d more)" % (lvl.times_caught - caught_before))
	_check(lvl.get("_bark_stage") == 3, "every chase line from Part Three was spoken")
	if not finished:
		return _finish()
	Game.player.invulnerable = true
	lvl.charge = 0.99
	if journey:
		_check(not Game.has_save(), "no checkpoint is written during the Prologue")
		ok = await _advance_until(func() -> bool: return Game.current_level_id == "clearing" and is_instance_valid(Game.level) and Game.level != lvl, 3000)
		_check(ok and Game.flag("prologue_done"), "the portal carries the journey into Episode I")
		_check(not Game.standalone_prologue and not Game.prologue_continues, "the run is a normal Episode I run after the portal")
		_check(Game.has_save() and Game.save_summary().begins_with("Heartwood Clearing"), "arriving in the Heartwood writes the Episode I checkpoint")
		# The wake-up with Elara follows, exactly as in a New Game.
		await _test_heartwood()
		return
	ok = await _advance_until(func() -> bool:
		var scene := get_tree().current_scene
		return scene != null and scene.scene_file_path == "res://scenes/main/title.tscn", 3000)
	_check(ok and Game.flag("prologue_done"), "standalone portal returns to title")
	_check(not Game.has_save() and not Game.standalone_prologue, "no campaign save created or replay state left behind")
	_finish()


func _test_heartwood() -> void:
	var ok := await _advance_until(func() -> bool: return Game.current_level_id == "clearing" and is_instance_valid(Game.level), 600)
	_check(ok and Game.flag("prologue_done"), "Episode I starts after the portal")
	if not ok:
		return _finish()
	var clearing := Game.level
	ok = await _advance_until(func() -> bool: return "stranger" in Quests.active(), 3000)
	_check(ok, "Elara finds the boy")
	var knate: Node2D = clearing.knate
	_check(not knate.sprite.visible and clearing._pose.frame == clearing.Pose.OUT, "Knate has collapsed after calling for Grandpa")
	clearing._on_wake(Game.player)
	ok = await _advance_until(func() -> bool: return is_instance_valid(clearing._pose) and clearing._pose.frame == clearing.Pose.SHOCK, 900)
	_check(ok, "Knate sits up in shock after the nightmare")
	ok = await _advance_until(func() -> bool: return Game.flag("knate_joined"), 2000)
	_check(ok, "Knate wakes from the nightmare and joins Elara")
	_finish()


func _finish() -> void:
	printerr("prologue_test: %d failure(s)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
