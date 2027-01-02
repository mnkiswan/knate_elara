extends Node
## Opening story: storybook pages, the cinematic pursuit and defense,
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
	var pages_seen := {}
	for i in pages.size():
		titles[lvl._story_heading.text] = true
		var picture: AtlasTexture = lvl._story_art.texture
		pages_seen[[picture.atlas.resource_path,picture.region]] = true
		_check(lvl._story_caption.text == pages[i][1], "page %d shows its words" % (i + 1))
		if pages[i][0] == 3:
			_check(lvl.get("_siege_db") > -30.0, "the palace fight is heard from the night page")
		await _frames(4)
		lvl._step_storyboard(1)
	_check(pages_seen.size() == pages.size(), "each page has a distinct illustration")
	_check(titles.size() == 3, "headings name all three parts")
	ok = await _advance_until(func() -> bool: return is_instance_valid(lvl._flight), 120)
	_check(ok and not Game.player.controls_enabled, "the original flight starts under cinematic control")
	if not ok: return _finish()
	var film: AnimationPlayer = lvl._flight.get_node("AnimationPlayer")
	_check(film.current_animation == "BasementAnimation" and lvl._flight.get_node("enemy").get_child_count() == 6, "six guards pursue Knate and Grandpa")
	ok = await _advance_until(func() -> bool: return film.current_animation == "BasementScene_2", 2500)
	_check(ok, "Grandpa begins the ritual")
	ok = await _advance_until(func() -> bool: return lvl._charging, 600)
	_check(ok and Game.player.controls_enabled and Quests.is_active("defend"), "cinematic hands control directly to defense")
	if not ok: return _finish()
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
	_check(not knate.interact.enabled, "Wake waits for both objects")
	for prop in [clearing.sword, clearing.book]:
		prop.get_node("Interactable").interact(Game.player)
		ok = await _advance_until(func() -> bool: return not Director.busy, 900)
		_check(ok and not prop.visible, "Elara collected the object")
	_check(knate.interact.enabled, "Both objects unlock wake")
	knate.interact.interact(Game.player)
	ok = await _advance_until(func() -> bool: return is_instance_valid(clearing._pose) and clearing._pose.frame == clearing.Pose.SHOCK, 900)
	_check(ok, "Knate sits up in shock after the nightmare")
	ok = await _advance_until(func() -> bool: return Game.flag("knate_joined"), 2000)
	_check(ok, "Knate wakes from the nightmare and joins Elara")
	_finish()


func _finish() -> void:
	printerr("prologue_test: %d failure(s)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
