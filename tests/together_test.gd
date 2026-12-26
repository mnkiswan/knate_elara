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
	var profile := "KnateStoryTest" + str(Time.get_ticks_usec())
	ProjectSettings.set_setting("application/config/custom_user_dir_name",profile)
	if not OS.get_user_data_dir().ends_with(profile):
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
	ProjectSettings.set_setting("application/forest_demo_test",true)
	Game._reset_progress()
	for key in ["tour_home","tour_started","tour_market","met_elder","knate_joined","has_sword","falls_intro","maze_intro","clearing_intro"]:
		Game.set_flag(key)
	Game.set_flag("first_bed","the bench")
	Life.start_calendar()
	Game.set_flag("story_day_1")
	Game.add_coins(70)
	Quests.start("berries","Berries","Gather",6)
	Quests.complete("berries")
	await _goto("home","cook")
	var area := _reach()
	for it in get_tree().get_nodes_in_group("garden_bed"):
		_check(_reachable(area,it.global_position),"Bed accessible "+str(it.global_position))
	for step in 3:
		await _use("Till soil" if step==0 else ("Sow seeds" if step==1 else "Water "))
	_check(Game.flag("garden_0",{}).has("water"),"tilled, planted and watered")
	await _use("Tend animals")
	await _use("Tend animals")
	_check(Game.item_count("egg")==1,"animal care once daily")
	await _use("Our homestead")
	await _frames(5)
	_check(get_tree().get_nodes_in_group("garden_bed").size()==6,"extended beds")
	_check(Game.save_game() and Game.load_game(),"garden saved")
	await _idle()
	await _frames(60)
	_check(Game.flag("raise_chicken") and Game.flag("garden_0",{}).has("crop"),"reload")
	Life.advance_to(3)
	_check(Life.day()==1,"skip refused")
	Life.advance_to(2)
	_check(Life.day()==2 and Life.pending(),"story day")
	Life.advance_to(3)
	_check(Life.day()==2,"pending event blocks sleep")
	Game.set_flag("story_day_2")
	await _goto("home","cook")
	await _use("Harvest ")
	_check(Game.item_count("carrot")==2,"harvest")
	Game.set_flag("garden_0",{"age":0,"crop":"tomato"})
	Life.advance_to(3)
	_check(Game.flag("garden_0").age==0,"dry bed")
	Game.set_flag("story_day_3")
	Life.advance_to(4)
	_check(Game.flag("garden_0").age==1,"rain")
	for place in Heartwood.MAPS + ["living_room","kitchen"]:
		await _goto(place)
		_check(Game.level.buddy!=null and Game.level.buddy.leader==Game.player,"together in "+place)
		if place == "forest_lake":
			var spot := get_tree().get_first_node_in_group("bank_fishing").get_parent() as FishingSpot
			Game.set_flag("rod_pair")
			Game.set_flag("bait_count",5)
			spot._on_fish(Game.player)
			await _frames(4)
			var cast := get_tree().get_first_node_in_group("fishing_game") as FishingGame
			_check(cast.ZONE_H > 150 and cast._bite_at < 1 and Game.flag("bait_count")==4,"bait and rods")
			cast._finish(true,"Test")
			await _frames(110)
			_check(Game.level.buddy.sprite.visible and Game.item_count("perch")==1 and Game.item_count("fish")==1,"two catches and restored sprites")
			_check(HomeLife.cook("fish_pie") and Market.sell({},"fish_pie"),"farm egg and fish cooked and sold")
		for it in get_tree().get_nodes_in_group("forest_cache"):
			_check(_reachable(_reach(),it.global_position),"cache in "+place)
	printerr("Together failures ",fails)
	get_tree().quit(int(fails>0))

func _use(prefix: String) -> void:
	for it in get_tree().get_nodes_in_group("interactables"):
		if it.prompt.begins_with(prefix):
			Game.player.position = it.position+Vector2(0,60)
			it.interact(Game.player)
			await _idle(500)
			return
	_check(false,"missing "+prefix)

func _physics_process(delta: float) -> void:
	if UI.dialogue._choice_mode:
		if Engine.get_physics_frames()%8 == 0:
			UI.dialogue.choice_made.emit(0)
		return
	super._physics_process(delta)
