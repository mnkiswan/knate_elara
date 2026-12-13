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


func _physics_process(_d: float) -> void:
	if _advance and Director.busy and Engine.get_physics_frames() % 8 == 0:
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


func _goto(id: String, spawn := "start") -> void:
	Game.current_level_id = ""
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
	_check(Quests.is_active("tour") and Heartwood.next_stop().level == "forest_bridge", "finishing the maze starts the Heartwood tour")
	_check(Heartwood._first_hop("maze", "village") == "forest_bridge", "route maze → market goes through the River Bridge")
	_check(Heartwood._first_hop("forest_bridge", "forest_crossroads") == "forest_bank", "route bridge → Elder goes along the riverbank")

	# 4 · River Bridge: three flowers.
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
	_check(Game.flag("tour_flowers") and Heartwood.next_stop().flag == "met_thorn", "flowers picked → next stop is Thorn")
	var south_exit = Heartwood._exits_to(Game.level, "forest_south")[0]
	_check(Game.objective != null and (Game.objective as Vector2).distance_to(south_exit.global_position) < 5.0, "the arrow points at the road to Thorn's")

	# 7 · Sandy Approach: Thorn.
	await _goto("forest_south", "from_4_1")
	reach = _reach()
	var thorn: Node2D = Game.level.get_meta("poi_met_thorn")
	_check(thorn != null and _reachable(reach, thorn.global_position), "Thorn stands where you can reach him")
	_check(get_tree().get_nodes_in_group("critters").filter(func(c): return c.kind in ["cow", "sheep", "chicken"]).size() >= 10, "Thorn's farm has cows, sheep and chickens")
	await _interact(thorn)
	_check(Game.flag("met_thorn") and Heartwood.next_stop().flag == "tour_offering", "meeting Thorn → next stop is the Statues")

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

	# 9 · Crossroads: Elder Willowbark.
	await _goto("forest_crossroads", "from_8_1")
	reach = _reach()
	var elder: Node2D = Game.level.get_meta("poi_met_elder")
	_check(elder != null and _reachable(reach, elder.global_position), "the Elder can be reached at his tree")
	await _interact(elder)
	_check(Game.flag("met_elder") and Heartwood.next_stop().flag == "tour_market", "meeting the Elder → next stop is the market")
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

	# The first night: look around as Knate while Elara cooks, dinner, bed.
	var n := 0
	while not Quests.is_active("first_night") and n < 3000:
		await get_tree().physics_frame
		n += 1
	_check(Quests.is_active("first_night") and Game.player.character_id == "knate", "Knate explores the glade while Elara cooks")
	var looks: Array = get_tree().get_nodes_in_group("interactables").filter(func(i): return i.prompt.begins_with("Look at"))
	_check(looks.size() >= 5, "there are things to look at (%d)" % looks.size())
	reach = _reach()
	_check(looks.all(func(i): return _reachable(reach, i.global_position)), "every one of them can be reached")
	for i in 3:
		await _interact(looks[i])
	n = 0
	while not Quests.is_active("sleep") and n < 6000:
		await get_tree().physics_frame
		n += 1
	_check(Quests.is_done("first_night") and Game.item_count("water") >= 1, "dinner is served and Elara gives the first flask")
	var beds: Array = get_tree().get_nodes_in_group("interactables").filter(func(i): return i.prompt.begins_with("Sleep on"))
	_check(beds.size() == 3 and beds.all(func(i): return _reachable(reach, i.global_position)), "three places to sleep, all reachable")
	await _interact(beds[0])
	n = 0
	while not Life.resting() and n < 3000:
		await get_tree().physics_frame
		n += 1
	_check(Life.resting() and Life.day() == 0 and str(Game.flag("first_bed", "")) != "", "sleeping starts free days, not the seasons")
	_check(Life._free_intro_lines()[1].contains("FLOOR"), "Elara finds him on the floor in the morning")
	n = 0
	while get_tree().get_nodes_in_group("season_gate").is_empty() and n < 6000:
		await get_tree().physics_frame
		n += 1
	await _idle(6000)
	_check(Game.level.level_id == "home" and get_tree().get_nodes_in_group("season_gate").size() == 1, "the garden gate offers the next season")
	var east: Node = Game.level.get_node("Exits/East")
	_check(east.enabled, "on free days the east road is open too")
	# Sleep: a new day, still free.
	var day0 := Jobs.day()
	var sleep_spot: Array = get_tree().get_nodes_in_group("interactables").filter(func(i): return i.prompt == "Sleep until tomorrow")
	_check(sleep_spot.size() == 1 and _reachable(_reach(), sleep_spot[0].global_position), "there is a bed for free days")
	if sleep_spot.size() == 1:
		await _interact(sleep_spot[0])
	n = 0
	while Jobs.day() == day0 and n < 3000:
		await get_tree().physics_frame
		n += 1
	_check(Jobs.day() == day0 + 1 and Life.resting(), "sleeping on a free day starts a new free day")
	n = 0
	while get_tree().get_nodes_in_group("season_gate").is_empty() and n < 6000:
		await get_tree().physics_frame
		n += 1
	await _idle(6000)
	var gate: Node = get_tree().get_nodes_in_group("season_gate")[0]
	await _interact(gate.get_child(0))
	n = 0
	while Life.day() < 1 and n < 3000:
		await get_tree().physics_frame
		n += 1
	_check(Life.day() == 1 and Life.active() and Life.step() == "morning", "the gate starts Spring when you choose")

	printerr("heartwood_test: %d failure(s)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
