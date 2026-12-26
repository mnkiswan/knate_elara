extends "res://tests/heartwood_test.gd"

var room := ""
var count := 0
var fought := false

func _ready() -> void:
	if get_tree().current_scene == self:
		var d := Node.new()
		d.set_script(get_script())
		d.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child.call_deferred(d)
		return
	var profile := "KnateMealTest"+str(Time.get_ticks_usec())
	ProjectSettings.set_setting("application/config/custom_user_dir_name",profile)
	if not OS.get_user_data_dir().ends_with(profile):
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
	ProjectSettings.set_setting("application/forest_demo_test",true)
	Game._reset_progress()
	for key in ["tour_home","tour_started","tour_market","met_elder","knate_joined","has_sword","falls_intro","maze_intro","clearing_intro"]:
		Game.set_flag(key)
	Game.goto_level("home","start",0.05)
	for i in 3600:
		await _frames(1)
		if Quests.is_active("first_night"): break
	_check(Game.level.buddy != null,"pair on arrival")
	for it in get_tree().get_nodes_in_group("first_night_inspections").slice(0,3):
		it.interact(Game.player)
		await _idle()
	for i in 5000:
		await _frames(1)
		if Quests.is_active("sleep"): break
	_check(Game.item_count("water")>0 and Quests.is_active("sleep"),"first dinner to bedtime")
	Life.start_calendar()
	Game.set_flag("first_supper","")
	Quests.complete("sleep")
	Game.set_flag("story_day_1")
	await _goto("living_room")
	await Game.level._rest()
	_check(Game.player.visible and Game.level.buddy.visible,"stand after sitting")
	Game.add_item("honey_pancakes")
	await _goto("home","cook")
	await _frames(70)
	await Game.level.breakfast()
	_check(Game.item_count("honey_pancakes")==0 and Game.flag("breakfast_day")==1,"breakfast")
	await _goto("kitchen")
	await _frames(80)
	await Game.level.serve("fish_pie")
	_check(not Game.level.buddy.scripted,"pair released after supper")
	printerr("Meal failures ",fails)
	get_tree().quit()

func _physics_process(delta: float) -> void:
	if UI.dialogue._choice_mode:
		if Engine.get_physics_frames()%8==0: UI.dialogue.choice_made.emit(0)
		return
	super._physics_process(delta)
