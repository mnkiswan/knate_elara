extends Node
## Daily life in the Heartwood: Knate's and Elara's bags and the shared
## purse, buying and selling at the market, notice-board gigs, favours,
## forest forage and events, snake-nest loot and bounty, cooking at home,
## and a new day bringing the gigs back.
##   godot --headless --fixed-fps 60 --path . res://tests/daily_life_test.tscn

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
	var profile := "KnateDailyLifeTest" + str(Time.get_ticks_usec())
	ProjectSettings.set_setting("application/config/custom_user_dir_name", profile)
	if not OS.get_user_data_dir().ends_with(profile):
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
	Game._reset_progress()
	for f in ["prologue_done", "clearing_intro", "falls_intro", "maze_intro"]:
		Game.set_flag(f)

	for f in ["tour_started", "tour_flowers", "met_thorn", "tour_offering", "met_elder"]:
		Game.set_flag(f)

	# --- Bags and purse ------------------------------------------------
	Game.add_item("carrot", 2)
	Game.add_item("willow_tea")
	_check(Game.holder("carrot") == "elara" and "carrot" in Game.bag("elara"), "food lands in Elara's bag")
	_check(Game.holder("willow_tea") == "knate" and "willow_tea" in Game.bag("knate"), "remedies land in Knate's bag")
	Game.give_item("carrot", "knate")
	_check("carrot" in Game.bag("knate") and not "carrot" in Game.bag("elara"), "Elara can hand carrots to Knate")
	_check(Game.item_count("carrot") == 2, "giving keeps the count")

	# --- The market: purse, shops, notice board -------------------------
	await _goto("village", "from_12_1")
	_check(Game.flag("tour_market") and Game.coins == 20, "Elara hands over the purse at the market (20 coins)")
	var board: Node2D = Game.level.get_meta("notice_board", null)
	_check(board != null and _reachable(_reach(), board.global_position), "the notice board stands where you can reach it")
	var tansy := Market.by_id("tansy")
	_check(Market.buy(tansy, "sap_salt") and Game.coins == 14 and Game.item_count("sap_salt") == 1, "buying sap-salt from Tansy costs 6 coins")
	Game.coins = 2
	_check(not Market.buy(tansy, "ember_root") and Game.item_count("ember_root") == 0, "can't buy without the coins")
	Game.add_item("snake_scale", 2)
	_check("snake_scale" in Market.sellable(Market.by_id("yarrow")) and not "snake_scale" in Market.sellable(Market.by_id("pip")), "Yarrow buys anything; Pip only produce")
	_check(not "coin" in Market.sellable(Market.by_id("yarrow")), "keepsakes are never for sale")
	Market.sell(Market.by_id("yarrow"), "snake_scale")
	_check(Game.coins == 8 and Game.item_count("snake_scale") == 1, "selling a scale pays half price (6)")
	# The shop and satchel screens open and close.
	var gill: NPC = null
	for m in get_tree().get_nodes_in_group("merchants"):
		if m.get_meta("merchant") == "gill":
			gill = m
	Game.set_flag("met_gill")
	gill.interact.interact(Game.player)
	await _idle()
	_check(Quests.is_active("fav_fish_gill"), "Gill asks for a favour first (his rod snapped)")
	gill.interact.interact(Game.player)
	await _frames(60)
	await _idle()
	var shop := UI._modal_layer.get_children().filter(func(c): return c.get("merchant") != null)
	_check(shop.size() == 1 and shop[0].merchant.id == "gill", "talking to Gill opens his fish stall")
	if shop.size() == 1:
		shop[0].closed.emit()
	await _frames(10)
	_check(not get_tree().paused, "leaving the stall unpauses the game")
	UI.toggle_satchel()
	await _frames(5)
	_check(is_instance_valid(UI._satchel), "the Satchel opens")
	UI._satchel._show("jobs")
	await _frames(2)
	UI.toggle_satchel()
	await _frames(5)
	_check(not is_instance_valid(UI._satchel) and not get_tree().paused, "the Satchel closes")

	# --- Gigs from the notice board -------------------------------------
	_check(Jobs.board_today().size() >= 3, "the board has gigs today")
	Jobs.take("gig_firewood")
	_check(Quests.is_active("gig_firewood"), "taking a gig starts it")
	var handed: bool = await Jobs.on_talk("hazel", "Baker Hazel")
	_check(not handed and Quests.is_active("gig_firewood"), "Hazel waits for the firewood")
	Game.add_item("firewood", 3)
	var before := Game.coins
	handed = await Jobs.on_talk("hazel", "Baker Hazel")
	await _idle()
	_check(handed and Quests.is_done("gig_firewood") and Game.coins == before + 15 and Game.item_count("firewood") == 0, "Hazel takes the firewood and pays 15")
	_check(Jobs.listing().size() >= 1, "the Jobs tab lists it")
	Jobs.take("gig_bread_run")
	_check(Game.item_count("parcel") == 1, "the bread run hands you Hazel's basket")

	# --- Forest: forage, events, a favour, nest bounty -------------------
	Jobs.take("gig_bounty")
	await _goto("forest_farm", "from_4_1")
	var forage := get_tree().get_nodes_in_group("forage")
	_check(forage.size() >= 5, "the farm has things to gather (%d)" % forage.size())
	var reach := _reach()
	_check(forage.filter(func(f): return _reachable(reach, (f.get_parent() as Node2D).global_position)).size() >= 4, "most of it can be reached")
	var wren: NPC = null
	var basil: NPC = null
	for r in get_tree().get_nodes_in_group("residents"):
		if r.display_name == "Farmer Wren":
			wren = r
		_check(not r.display_name.begins_with("Gardener "), "no gardener on farm")
	wren.interact.interact(Game.player)
	await _idle()
	_check(Quests.is_done("gig_bread_run") and Game.item_count("parcel") == 0, "Wren takes Hazel's bread")
	await _goto("forest_bridge")
	for r in get_tree().get_nodes_in_group("residents"):
		if r.display_name == "Gardener Basil":
			basil = r
	basil.interact.interact(Game.player)
	await _idle()
	_check(Quests.is_active("fav_rake"), "Basil asks for help raking")
	reach = _reach()
	var piles := get_tree().get_nodes_in_group("interactables").filter(func(i): return i.prompt == "Rake the leaves")
	_check(piles.size() == 4, "four leaf piles appear")
	for p in piles:
		_check(_reachable(reach, p.get_parent().global_position), "leaf pile reachable")
		await _interact(p.get_parent())
	_check(Game.flag("rake_done"), "raking them all finishes the job")
	for r in get_tree().get_nodes_in_group("residents"):
		if r.display_name == "Gardener Basil":
			r.interact.interact(Game.player)
	await _idle()
	_check(Quests.is_done("fav_rake") and Game.item_count("honey_jar") == 1, "Basil gives a jar of honey")
	await _goto("forest_farm", "from_4_1")
	var nest: SnakeNest = null
	for n in Game.level.world.get_children():
		if n is SnakeNest:
			nest = n
	nest._reward()
	_check(Game.item_count("snake_scale") >= 2 and Game.flag("bounty_nest"), "clearing a nest drops scales and earns the bounty")
	before = Game.coins
	handed = await Jobs.on_talk("yarrow", "Trader Yarrow")
	await _idle()
	_check(handed and Game.coins == before + 30, "Yarrow pays the snake bounty")

	# --- Home: cooking and a new day ------------------------------------
	Game.add_item("egg", 1)
	_check(HomeLife.can_cook("honey_pancakes"), "honey + egg makes pancakes")
	Jobs.take("home_cook")
	_check(HomeLife.cook("honey_pancakes") and Game.item_count("honey_pancakes") == 1 and Quests.is_done("home_cook"), "cooking together finishes the home job")
	var d := Jobs.day()
	Jobs.new_day()
	_check(Jobs.day() == d + 1 and not Jobs.done("gig_firewood") and not Game.flag("cooked_today"), "a new day brings the gigs back")
	_check(Jobs.done("fav_rake"), "favours stay done")

	printerr("daily_life_test: %d failure(s)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
