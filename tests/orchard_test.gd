extends Node
## Run with --headless --fixed-fps 60 res://tests/orchard_test.tscn
var failed := false

func check(ok:bool,label:String):
	print(("PASS " if ok else "FAIL ")+label)
	failed = failed or not ok

func _physics_process(_d:float):
	if Director.busy and Engine.get_physics_frames()%6==0:
		if UI.dialogue.get("_choice_mode"):
			UI.dialogue.choice_made.emit(0)
		else:
			var e := InputEventAction.new()
			e.action = "advance"
			e.pressed = true
			Input.parse_input_event(e)

func frames(n:int):
	for i in n: await get_tree().process_frame
func _ready() -> void:
	if get_tree().current_scene == self:
		var d := Node.new()
		d.set_script(get_script())
		d.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child.call_deferred(d)
		return
	var profile := "OrchardTest" + str(Time.get_ticks_usec())
	ProjectSettings.set_setting("application/config/custom_user_dir_name", profile)
	if not OS.get_user_data_dir().ends_with(profile):
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
	Game._reset_progress()
	for f in ["prologue_done", "clearing_intro", "falls_intro", "maze_intro"]:
		Game.set_flag(f)


	Game.set_flag("knate_joined")
	Game.goto_level("maze","start",0.01)
	await frames(80)
	var l = Game.level
	var r = l.run
	print("LANES ",r.lanes.size()," FRUIT ",l.fruit.size())
	var reachable = load("res://tests/tools/overview.gd").new()._flood(l)
	var todo := [Vector2i(0,14)]
	var seen := {Vector2i(0,14):0}
	var ends := 0
	var open := true
	while not todo.is_empty():
		var cell = todo.pop_front()
		if r.lanes[cell].size()==1: ends += 1
		for n in r.lanes[cell]:
			if not seen.has(n):
				seen[n] = seen[cell]+1
				todo.append(n)
	check(seen.size()==r.lanes.size() and ends>=4 and seen[Vector2i(14,0)]>=50,"connected maze with false routes and a long path to the bridge")
	for spot in get_tree().get_nodes_in_group("orchard_hedges") + [l.get_node("Exits/East")]:
		var pos:Vector2 = spot.global_position
		var radius := 100.0
		if spot is Sprite2D:
			pos += l.fruit[0]._inter.position
			radius = l.fruit[0]._inter.radius
		var near := false
		for cell in reachable:
			if (Vector2(cell)*64+Vector2(32,32)).distance_to(pos)<radius:
				near = true
				break
		if not near: print("UNREACHABLE ",spot.global_position)
		open = open and near
	check(open,"walkable route to fruit and exit")
	var snakes := get_tree().get_nodes_in_group("enemies")
	check(snakes.size()==5 and r.flowers.size()==3,"five combat actors and three blooms")
	for kind in ["snake_roamer","snake_speedy","snake_tank","snake_ambush","snake_spitter"]:
		var scene := "res://scenes/actors/%s.tscn" % kind
		check(snakes.any(func(e): return e is Snake and e.scene_file_path==scene and e.hp>0),kind+" uses its native scene")
	var hit := Combat.Hit.new()
	hit.damage = 1
	r.streak = 2
	Game.player.iframes = 0
	check(Game.player.take_hit(hit) and r.streak==0,"damage breaks the clean streak")
	Game.player.position=r.point(Vector2i(3,10))
	await frames(8)
	check(Game.player.iframes>6 and not Game.player.take_hit(hit) and r.flowers.size()==2,"flower protects against real damage")
	Game.player.position=l.marker("start",Vector2.ZERO)
	var start := Game.item_count("berries")
	for i in 6:
		l.fruit[i]._inter.interact(Game.player)
		await frames(5)
		for j in 600:
			if not Director.busy: break
			await frames(1)
	check(Game.item_count("berries")==start+6 and Game.flag("clean_run_berries"),"six picks and streak bonus")
	check(Game.flag("maze_call","")=="whistle","signal conversation")
	check(Quests.is_done("berries") and l.get_node("Exits/East").enabled and Quests.is_active("tour"),"bridge unlocked and tour started")
	check(Game.objective==null,"no arrow to the bridge")
	check(not Game.flag("maze_five_hives"),"carvings are optional")
	var found := 0
	for id in ["venom","stone","viper","ember","dart"]:
		var spot = l.world.find_child("Carving_"+id,true,false)
		if not spot: continue
		for cell in reachable:
			if (Vector2(cell)*64+Vector2(32,32)).distance_to(spot.global_position)<spot.radius:
				found += 1
				break
		spot.interact(Game.player)
		for j in 1200:
			if not Director.busy: break
			await frames(1)
		check(Game.flag("maze_read_"+id) and spot.prompt.begins_with("Reread"),"read "+id)
	check(found==5 and Game.flag("maze_five_hives"),"five reachable carvings unlock the ending")

	Game.current_level_id=""
	Game.goto_level("maze","start",0.01)
	await frames(80)
	check(Game.level.fruit.size()==14 and Game.level.get_node("Exits/East").enabled,"reentry keeps harvest and gate")
	check(Game.level.world.find_child("Carving_dart",true,false).prompt.begins_with("Reread"),"carving progress on reentry")
	Life.start_calendar()
	Game.set_flag("hw_day",20)
	Game.set_flag("life_step","out")
	Game.current_level_id=""
	Game.goto_level("maze","start",0.01)
	await frames(80)
	for j in 600:
		if not Director.busy: break
		await frames(1)
	check(Game.level.fruit.size()==20 and Quests.is_active("life_berries"),"fresh Day 20 crop")
	for i in 6:
		Game.level.fruit[i]._inter.interact(Game.player)
		await frames(5)
		for j in 600:
			if not Director.busy or Life.step()=="evening": break
			await frames(1)
	check(Quests.is_done("life_berries") and Life.step()=="evening","Day 20 harvest sends the party home")
	get_tree().quit(1 if failed else 0)
