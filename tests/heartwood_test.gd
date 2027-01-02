extends Node
## The Heartwood tour (storyboard scenes 4–13) plays end to end:
## maze → bridge flowers → Thorn → statues → Elder → market → home dinner,
## every story NPC is reachable, the arrow always points somewhere, and the
## maps are populated with people and animals.
##   godot --headless --fixed-fps 60 --path . res://tests/heartwood_test.tscn

var fails := 0
var _advance := true


func _check(ok: bool, what: String) -> void:
	printerr(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


var flower_step := 0
var missed := false

func _play_day(today: int) -> void:
	await _idle(6000)
	var route: Array = load("res://src/levels/heartwood_days.gd").ROUTES[today]
	for task in route:
		if Game.current_level_id != task[0]:
			await _goto(task[0])
		var it := get_tree().get_first_node_in_group("day_activity") as Interactable
		_check(it != null and it.prompt == task[2] and _reachable(_reach(), it.global_position), "Day %d reachable: %s" % [today, task[2]])
		if not it: return
		if today == 10 and task[0] == "forest_east":
			_check(Game.save_game() and Game.load_game(), "reload in the middle of a delivery")
			await _idle()
			for frame in 120:
				if get_tree().get_first_node_in_group("day_activity"): break
				await _frames(1)
			it = get_tree().get_first_node_in_group("day_activity")
			_check(it != null and it.prompt == task[2], "delivery resumed on the correct basket")
		if not it: return
		await _interact(it)
		await _frames(22)
		await _idle()
	_check(not Life.pending(), "Day %d finished" % today)

func _physics_process(_d: float) -> void:
	if _advance and Director.busy and Engine.get_physics_frames() % 8 == 0:
		var meter = get_tree().get_first_node_in_group("day_meter")
		if meter:
			if not missed and meter.elapsed > 0.2 and meter.cursor < 0.4:
				meter.strike()
				missed = true
				_check(meter.margin > 0.13 and meter.ready_for_input, "miss widens the window and retries")
			elif absf(meter.cursor-meter.target) < 0.13:
				var tap := InputEventAction.new()
				tap.action = "interact"
				tap.pressed = true
				Input.parse_input_event(tap)
			return
		if UI.dialogue._choice_mode and Life.day() in [1,3,10,40,50,51]:
			var answer := 0
			if Life.day() == 10: answer = int(Game.flag("activity_10",1))-1
			if Life.day() == 40:
				answer = [2,0,1,0][flower_step%4]
				flower_step += 1
			UI.dialogue.choice_made.emit(answer)
			return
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


# Outings finish in the evening. Only a night in the living room advances
# the calendar now, including the quiet days between story events.
func _sleep_until(date: int) -> void:
	await _idle(4500)
	await _goto("living_room")
	await Game.level.sleep()
	await _idle(4500)
	_check(Life.day() == date, "sleep leads to Day %d" % date)


func _goto(id: String, spawn := "start") -> void:
	while Game.transitioning:
		await _frames(1)
	Game.goto_level(id, spawn, 0.01)
	await _frames(20)
	while Game.transitioning or Game.level == null or Game.level.level_id != id:
		await get_tree().physics_frame
	await _idle()


## Cells a player can reach from where they stand (64 px flood fill).
func _reach() -> Dictionary:
	var lvl: Level = Game.level
	return load("res://tests/tools/overview.gd").new()._flood(lvl)


# The rice farmers stand in water. Check the actual talk radius from dry cells.
func _can_talk(reach: Dictionary, resident: Resident) -> bool:
	for cell in reach:
		var point := Vector2(cell) * 64.0 + Vector2(32, 32)
		if point.distance_to(resident.interact.global_position) <= resident.interact.radius:
			return true
	return false


func _reachable(reach: Dictionary, p: Vector2) -> bool:
	var c := Vector2i((p / 64.0).floor())
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			if reach.has(c + Vector2i(dx, dy)):
				return true
	return false


func _interact(node: Node) -> void:
	var it: Interactable = node if node is Interactable else null
	if it == null:
		for c in node.get_children():
			if c is Interactable:
				it = c
	Game.player.global_position = (node as Node2D).global_position + Vector2(0, 40)
	await _frames(2)
	it.interact(Game.player)
	await _idle()


func _ready() -> void:
	if get_tree().current_scene == self:
		var d := Node.new()
		d.set_script(get_script())
		d.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child.call_deferred(d)
		return
	var profile := "KnateHeartwoodTest" + str(Time.get_ticks_usec())
	ProjectSettings.set_setting("application/config/custom_user_dir_name", profile)
	if not OS.get_user_data_dir().ends_with(profile):
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
	Game._reset_progress()
	for f in ["prologue_done", "clearing_intro", "falls_intro", "maze_intro"]:
		Game.set_flag(f)

	# Maze done → the tour begins and points east.
	Heartwood.begin_tour()
	_check(Quests.is_active("tour") and Heartwood.next_stop().level == "forest_crossroads", "finishing the maze starts the Heartwood tour")
	_check(Heartwood._first_hop("maze", "village") == "forest_bridge", "route maze → market goes through the River Bridge")
	_check(Heartwood._first_hop("forest_bridge", "forest_crossroads") == "forest_bank", "route bridge → Elder goes along the riverbank")

	# Optional gardens remain playable on a free day after the storm.
	Life.start_calendar()
	Game.set_flag("hw_day", 4)
	await _goto("forest_bridge")
	var reach := _reach()
	_check(Game.flag("intro_forest_bridge"), "Elara introduces the River Bridge")
	_check(Quests.is_active("flowers"), "flower task starts at the bridge")
	_check(get_tree().get_nodes_in_group("critters").size() >= 30, "the garden has animals and insects (%d)" % get_tree().get_nodes_in_group("critters").size())
	_check(get_tree().get_nodes_in_group("residents").size() >= 3, "the garden has people")
	var picks := []
	for it in get_tree().get_nodes_in_group("interactables"):
		if it.is_in_group("prayer_picks") and it.enabled:
			picks.append(it)
	_check(picks.size() >= 3, "at least three mature flowers to pick")
	_check(picks.all(func(p): return _reachable(reach, p.global_position)), "every flower can be reached")
	await _interact(picks[0])
	_check(not Game.level.world.get_node("Prop57").visible, "picked stem leaves the flower bed")
	await _goto("forest_bridge")
	_check(not Game.level.world.get_node("Prop57").visible, "picked stem stays absent on re-entry")
	Game.play_time += 120.0
	await _goto("forest_bridge")
	_check(Game.level.world.get_node("Prop57").visible, "picked flower regrows")
	picks = get_tree().get_nodes_in_group("interactables").filter(func(it): return it.is_in_group("prayer_picks") and it.enabled)
	_check(picks.size() == 2 and picks.all(func(p): return p.get_meta("bloom") != "sky_bloom"), "only yellow and green remain after picking blue")
	await _interact(picks.back())
	await _interact(picks.front())
	_check(Game.item_count("flower") == 3 and picks.all(func(p): return not p.enabled), "only three prayer flowers can be taken")
	await _idle()
	_check(Game.flag("tour_flowers") and Heartwood.next_stop().flag == "met_elder", "optional flowers do not change the story")
	var bank_exit = Heartwood._exits_to(Game.level, "forest_bank")[0]
	_check(Game.objective != null and (Game.objective as Vector2).distance_to(bank_exit.global_position) < 5.0, "the route points to East Riverbank")

	# 7 · Sandy Approach: Thorn.
	await _goto("forest_south", "from_4_1")
	reach = _reach()
	var thorn: Node2D = Game.level.get_meta("poi_met_thorn")
	_check(thorn != null and _reachable(reach, thorn.global_position), "Thorn stands where you can reach him")
	_check(get_tree().get_nodes_in_group("critters").filter(func(c): return c.kind in ["cow", "sheep", "chicken"]).size() >= 10, "Thorn's farm has cows, sheep and chickens")
	await _interact(thorn)
	_check(Game.flag("met_thorn") and Heartwood.next_stop().flag == "met_elder", "meeting Thorn does not change the story")

	# 8 · East Riverbank: the Statues.
	await _goto("forest_bank", "from_4_1")
	reach = _reach()
	var shrine: Node2D = Game.level.get_meta("poi_tour_offering")
	_check(shrine != null and _reachable(reach, shrine.global_position), "the Statues can be reached")
	var plots := get_tree().get_nodes_in_group("prayer_plots")
	_check(plots.size() == 3 and plots.all(func(p): return p.global_position.y < 1080 and reach.keys().any(func(cell): return (Vector2(cell) * 64 + Vector2(32, 32)).distance_to(p.global_position) < p.radius)), "all three planting spots are reachable on the flower terrace")
	await _interact(plots[2])
	_check(Game.flag("prayer_planted", {}).get("statue_forest") == "leaf_bloom", "Forest takes green even when blue was picked first")
	_check(Game.flag("prayer_bouquet") == ["sky_bloom", "sun_bloom"], "only the green offering was consumed")
	_check(Game.item_count("flower") == 2 and not Game.flag("tour_offering"), "first transplant uses one flower")
	await _goto("forest_bank", "from_4_1")
	_check(get_tree().get_nodes_in_group("prayer_flowers").size() == 1, "first flower survives revisiting the bank")
	for plot in get_tree().get_nodes_in_group("prayer_plots"):
		await _interact(plot)
	_check(get_tree().get_nodes_in_group("prayer_flowers").size() == 3, "one living flower per statue")
	_check(Game.flag("tour_offering") and Game.item_count("flower") == 0, "the flowers are left at the Statues")

	_check(Game.flag("prayer_planted") == {"statue_water":"sky_bloom", "statue_land":"sun_bloom", "statue_forest":"leaf_bloom"}, "each guardian receives its color")
	var memories := get_tree().get_nodes_in_group("guardian_memories")
	_check(memories.size() == 3, "all three guardians remember their offerings")
	if memories.size() == 3:
		var before: Vector2 = Game.camera.zoom
		await _interact(memories[0])
		_check(Game.camera.follow and Game.camera.zoom.is_equal_approx(before), "listening restores the camera")
		_check(Game.item_count("flower") == 0 and get_tree().get_nodes_in_group("prayer_flowers").size() == 3, "listening preserves offerings")

	# Return to the arrival timeline for Willowbark.
	Game.flags.erase("heartwood_calendar")
	Game.flags.erase("hw_day")
	# 9 · Crossroads: Elder Willowbark.
	await _goto("forest_crossroads", "from_8_1")
	reach = _reach()
	var elder: Node2D = Game.level.get_meta("poi_met_elder")
	_check(elder != null and _reachable(reach, elder.global_position), "the Elder can be reached at his tree")
	await _interact(elder)
	_check(Game.flag("met_elder") and Heartwood.next_stop().flag == "tour_home", "meeting the Elder → head home via Eastern Road")
	_check(Heartwood._first_hop("forest_crossroads", "village") == "forest_bend", "route to the market goes through the Market Approach")

	# The other colony maps are populated and reachable.
	for m in [["forest_east", "from_9_1"], ["forest_bend", "from_9_1"], ["forest_farm", "from_4_1"], ["forest_lake", "from_5_1"]]:
		await _goto(m[0], m[1])
		reach = _reach()
		var people: Array = get_tree().get_nodes_in_group("residents")
		_check(people.size() >= 3 and people.filter(func(r): return _can_talk(reach, r)).size() >= 3, "%s has people you can walk up to (%d)" % [m[0], people.size()])
		_check(get_tree().get_nodes_in_group("critters").size() >= 10, "%s has animals and insects" % m[0])
		_check(people.all(func(r): return r.folk != ""), "%s: nobody wears a merchant's face" % m[0])
	# The gardeners and their seedlings live in the small west garden.
	await _goto("forest_bridge")
	reach = _reach()
	var gardeners := get_tree().get_nodes_in_group("residents").filter(func(r): return r.display_name.begins_with("Gardener "))
	_check(gardeners.size() == 2 and gardeners.all(func(r): return r.global_position.x < 970 and _can_talk(reach, r)), "both gardeners are reachable in the west garden")
	for it in get_tree().get_nodes_in_group("interactables").filter(func(i): return i.prompt == "Plant seedling"):
		_check(_reachable(reach, it.global_position), "seedling reachable")
		await _interact(it)
	await _idle()
	_check(Quests.is_done("farm_help") and Game.item_count("veg") == 1, "planting four seedlings earns Bramble's carrots")
	await _goto("forest_lake", "from_5_1")
	var grove := get_tree().get_nodes_in_group("grove_trees")
	_check(grove.size() == 18 and grove.all(func(tree): return tree.texture == Heartwood.PLANTS and tree.region_enabled), "all 18 grove trees use the original plant sheet")
	reach = _reach()
	var shakes := get_tree().get_nodes_in_group("interactables").filter(func(i): return i.prompt == "Shake tree")
	_check(shakes.size() == 18 and shakes.all(func(i): return _reachable(reach, i.global_position)), "all harvest sites accessible")
	var bread := Game.item_count("honey_bread")
	for index in [0, 1, 6, 12]:
		var it = shakes[index]
		var tree = it.get_parent().tree
		var ripe: Rect2 = tree.region_rect
		await _interact(it)
		_check(tree.region_rect != ripe and not it.enabled, "fruit disappears on shake")
		await _frames(38)
		for f in get_tree().get_nodes_in_group("interactables").filter(func(i): return i.prompt.begins_with("Pick up")):
			await _interact(f)
		await _idle()
		if index == 1:
			_check(Quests.quests.fruit.progress == 1, "two mangoes count as one fruit type")
	_check(Game.item_count("honey_bread") == bread + 1, "one picnic prize for three types")
	_check(Quests.is_done("fruit") and Game.item_count("coconut") == 1, "the grove gives a mango, a banana and a coconut")
	await _interact(shakes[2])
	await _goto("forest_lake", "from_5_1")
	_check(get_tree().get_nodes_in_group("interactables").filter(func(i): return i.prompt == "Shake tree").size() == 13, "picked trees stay bare on return")
	_check(get_tree().get_nodes_in_group("interactables").any(func(i): return i.prompt == "Pick up mango"), "missed fruit remains on return")
	Game.set_flag("hw_day", Jobs.day() + 1)
	await _goto("forest_lake", "from_5_1")
	_check(get_tree().get_nodes_in_group("interactables").filter(func(i): return i.prompt == "Shake tree").size() == 18, "fruit regrows after a night")
	Game.set_flag("hw_day", Jobs.day() - 1)
	# Farm → home is locked until the market.
	await _goto("forest_farm", "from_4_1")
	var home_exit = Heartwood._exits_to(Game.level, "home")[0]
	_check(home_exit.required_flag == "tour_market", "the farm road home waits until after the market")

	# 13 · Market, then home for dinner.
	await _goto("village", "from_12_1")
	_check(Game.flag("tour_market"), "the market arrival plays")
	_check(Game.level.get_node_or_null("World/Elder") == null, "the Elder is at his own tree, not the market")
	var talkers: Array = get_tree().get_nodes_in_group("interactables").filter(func(i): return i.get_parent() is NPC)
	_check(talkers.size() >= 9, "market stalls have shopkeepers to talk to")
	var merchants: Array = get_tree().get_nodes_in_group("merchants")
	var shop_names := {}
	for m in merchants:
		shop_names[m.display_name] = true
	_check(merchants.size() == 9 and shop_names.size() == 9, "nine merchants, each with their own name (%d)" % merchants.size())
	reach = _reach()
	_check(merchants.all(func(m): return _reachable(reach, m.global_position)), "every merchant can be walked up to at their stall")
	_check(get_tree().get_nodes_in_group("residents").all(func(r): return r.folk != ""), "market visitors are not merchant look-alikes")
	var south: Node = Game.level.get_node("Exits/South")
	_check(south.enabled and south.target_level == "home", "the south road leads home")
	_check(Game.objective != null, "the arrow points the way home")
	await _goto("home", "start")
	await _frames(60)
	await _idle(6000)
	_check(Game.flag("tour_home") and Quests.is_done("tour"), "arriving home finishes the tour")

	# The first night goes straight indoors without a sightseeing quota.
	var n := 0
	reach = _reach()
	var doors := get_tree().get_nodes_in_group("interactables").filter(func(i): return i.prompt == "Go upstairs for dinner")
	_check(doors.size() == 1 and _reachable(reach, doors[0].global_position), "dinner door is reachable")
	if doors.size() == 1:
		await _interact(doors[0])
	while not Quests.is_active("sleep") and n < 6000:
		await get_tree().physics_frame
		n += 1
	_check(not Quests.is_active("first_night") and Game.item_count("water") >= 1, "dinner is served and Elara gives the first flask")
	var beds: Array = get_tree().get_nodes_in_group("interactables").filter(func(i): return i.prompt.begins_with("Sleep on"))
	_check(beds.size() == 3 and beds.all(func(i): return _reachable(reach, i.global_position)), "three places to sleep, all reachable")
	if beds.is_empty():
		printerr("heartwood_test: no sleep interaction after dinner, stopping with %d failure(s)" % fails)
		get_tree().quit(1)
		return
	await _interact(beds[0])
	n = 0
	while not Life.resting() and n < 3000:
		await get_tree().physics_frame
		n += 1
	_check(Life.resting() and Life.day() == 1 and str(Game.flag("first_bed", "")) != "", "first dinner leads into Day 1")
	_check(Life._free_intro_lines()[1].contains("FLOOR"), "Elara finds him on the floor in the morning")
	n = 0
	await _play_day(1)
	_check(Game.level.level_id == "home" and Game.flag("story_day_1"), "Day 1 completes in the glade")
	var east: Node = Game.level.get_node("Exits/East")
	_check(east.enabled, "on free days the east road is open too")
	# Sleep: a new day, still free.
	await _goto("living_room")
	var day0 := Jobs.day()
	var sleep_spot: Array = get_tree().get_nodes_in_group("interactables").filter(func(i): return i.prompt == "Sleep")
	_check(sleep_spot.size() == 1 and _reachable(_reach(), sleep_spot[0].global_position), "there is a bed for free days")
	if sleep_spot.size() == 1:
		await _interact(sleep_spot[0])
	n = 0
	while Jobs.day() == day0 and n < 3000:
		await get_tree().physics_frame
		n += 1
	_check(Jobs.day() == day0 + 1 and Life.resting(), "sleeping on a free day starts a new free day")
	await _play_day(2)
	await _goto("home")
	_check(Game.flag("story_day_2") and Game.current_level_id == "home", "sleep triggers Day 2 once")
	Life.advance_to(5)
	_check(Life.day() == 2, "cannot skip Day 3")
	Life.advance_to(3)
	await _goto("home")
	await _play_day(3)
	_check(Game.flag("story_day_3") and Life.next_event() == 5, "Day 3 opens a gap before market day")
	await _sleep_until(4)
	await _sleep_until(5)
	for frame in 1200:
		if Quests.is_active("life_out"): break
		await _frames(1)
	_check(Life.active() and Life.info().level == "village" and Quests.is_active("life_out"), "Day 5 offers the market outing")
	var departure := get_tree().get_first_node_in_group("outing_departure")
	_check(is_instance_valid(departure), "market departure available")
	if departure:
		await _interact(departure)
		await _idle()
		_check(Game.current_level_id == "village" and Quests.is_active("life_errands"), "arrived at the market")
		if Game.current_level_id == "village":
			for merchant in Life.ERRANDS:
				var vendor := Game.level.world.get_node(merchant) as NPC
				await _interact(vendor.interact)
			for frame in 2400:
				if Game.flag("story_day_5") and not Game.transitioning and not Director.busy: break
				await _frames(1)
			await _sleep_until(6)
			await _frames(90)
			_check(Life.day() == 6 and Game.item_count("leaf_cloak") == 1, "three errands grant the cloak and open Day 6")
			_check(Game.save_game(), "saved Day 6")
			Game.set_flag("hw_day", 47)
			_check(Game.load_game(), "loaded the calendar checkpoint")
			await _idle()
			_check(Life.day() == 6 and Life.next_event() == 7 and Game.flag("story_day_5"), "Continue preserves the event and the next date")
	Game.set_flag("hw_day", 7)
	Game.set_flag("life_step", "out")
	await _goto("falls")
	_check(Quests.is_active("life_fish"), "Day 7 contest starts")
	Game.set_flag("hw_day", 20)
	await _goto("maze")
	var harvest_target = Game.objective
	Quests.progress("life_fish")
	_check(Game.objective == harvest_target and Life.day() == 20, "old contest cannot redirect the harvest guide")

	# Exercise the normal three quest updates and the automatic return home.
	Quests.quests.erase("life_fish")
	Game.set_flag("hw_day", 7)
	Game.set_flag("life_step", "out")
	await _goto("falls")
	for key in ["Spot1", "Spot2", "Spot3"]:
		var spot := Game.level.world.get_node(key) as FishingSpot
		_check(Game.objective == spot.global_position and spot.quest_id == "life_fish", "contest guides to " + key)
		_advance = false
		spot._on_fish(Game.player)
		for frame in 1200:
			var game := get_tree().get_first_node_in_group("fishing_game") as FishingGame
			if not game or game._stage == 9:
				printerr("Cast: ", game._title.text if game else "no panel", " / ", Game.player.get_parent().name)
				break
			if game._stage == 1:
				var bite := InputEventScreenTouch.new()
				bite.pressed = true
				game._input(bite)
				bite.pressed = false
				game._input(bite)
			elif game._stage == 2:
				var dest := game._fish_y * (game.BAR_H-70) + 35 - game.ZONE_H*0.5
				if game._zone_y + game._zone_v*0.12 > dest:
					Input.action_press("interact")
				else:
					Input.action_release("interact")
			await _frames(1)
		Input.action_release("interact")
		for frame in 100:
			if not spot.casting: break
			await _frames(1)
		_advance = true
		_check(spot.fish_left == 0, "caught a fish on " + key)
		await _frames(2)
	for frame in 3000:
		if is_instance_valid(Game.level) and Game.level.level_id == "home":
			break
		await get_tree().physics_frame
	_check(int(Game.flag("fast_bites",0)) == 3, "three quick hooks scored")
	_check(Quests.is_done("life_fish") and Game.current_level_id == "home", "Day 7 contest returns the party home")

	for frame in 2000:
		if Game.flag("story_day_7") and not Game.transitioning and not Director.busy: break
		await _frames(1)
	await _sleep_until(8)
	_check(Life.day() == 8 and Life.resting() and Life.next_event() == 10, "contest evening leads to free Day 8")
	_check(Life.EVENTS.keys() == [1,2,3,5,7,10,15,20,30,40,50,51,52], "all thirteen story dates")
	await _frames(90)
	for date in [10,15,30,40]:
		Game.set_flag("hw_day", date)
		await _goto("home")
		await _play_day(date)
		_check(Game.flag("story_day_%d" % date), "home event on Day %d" % date)
	Game.set_flag("hw_day", 49)
	Life.advance_to(50)
	Game.set_flag("life_step", "out")
	await _goto("clearing")
	Game.player.global_position = Game.level.marker("knate_fall")
	for frame in 3600:
		if Game.flag("story_day_50") and not Game.transitioning and not Director.busy: break
		await _frames(1)
	await _sleep_until(51)
	await _play_day(51)
	_check(Game.item_count("vine_bracelet") > 0 and Game.flag("story_day_51"), "Day 50 walk leads to Day 51 at home")
	Life.advance_to(52)
	await _goto("kitchen")
	var dinner := get_tree().get_first_node_in_group("final_dinner")
	_check(dinner != null and Life.pending(), "Day 52 waits for dinner")
	if dinner:
		await _interact(dinner)
		Life.advance_to(53)
		_check(Life.ongoing() and Life.day() == 52 and not Game.flag("abducted"), "declining dinner preserves free play")
		# Confirm the second option and let the existing cinematic play.
		dinner.interact(Game.player)
		for frame in 300:
			if UI.dialogue._choice_mode: break
			await _frames(1)
		_advance = false
		await _frames(3)
		if UI.dialogue._choice_mode:
			UI.dialogue._choices.get_child(1).pressed.emit()
		_advance = true
		for frame in 4800:
			if Game.flag("abducted"): break
			await _frames(1)
		_check(Game.flag("abducted") and Game.flag("story_day_52"), "Day 52 confirmation starts the rescue story")
		await _frames(300)
		_check(Quests.is_active("rescue") and Game.flag("bench_started") and Game.flag("has_sword"), "rescue begins with the unfinished bench")
	Game.set_flag("abducted", false)
	Game.set_flag("life_over", false)
	Game.flags.erase("heartwood_calendar")
	Game.set_flag("life_day", 2)
	Game.set_flag("life_step", "out")
	Life.migrate_save()
	_check(Life.day() == 7 and Life.info().level == "falls" and Life.active(), "legacy contest migrates to Day 7")
	printerr("heartwood_test: %d failure(s)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
