extends Node2D
## Shared plot state is saved in Game.flags. Only sleeping grows a crop.
const DAYS := {"carrot":1, "tomato":2, "cabbage":3}
const STOCK := {"chicken":[8,"egg"], "sheep":[16,"wool"], "cow":[24,"milk"]}
const WEATHER := ["Clear","Clear","Rain","Mist","Clear","Rain","Clear","Storm","Clear","Mist","Rain"]
const TRAILS := ["forest_bridge","forest_lake","forest_bank","forest_bend","forest_east","maze"]
var lvl: Level
var seconds := 0.0
var sky := ""
var last_hour := -1
var supper_points: Array[Interactable] = []
var supper_state := ""
var collecting := false
var check_time := 0.0

static func weather(date: int) -> String:
	return WEATHER[(date - 1) % WEATHER.size()]

static func wet(date: int) -> bool:
	return weather(date) in ["Rain","Storm"]

static func overnight() -> void:
	for i in 6:
		var key := "garden_%d" % i
		var bed: Dictionary = Game.flag(key, {})
		if bed.has("crop") and (wet(Life.day()) or int(bed.get("water",0)) == Life.day()):
			bed.age = mini(int(bed.age) + 1, DAYS[bed.crop])
			Game.set_flag(key, bed)
	Game.set_flag("farm_minutes",420)

const BookArt := preload("res://src/levels/somewhere_safe.gd")
var cookbook := preload("res://src/ui/house_menu.gd").new()


var prefer_market := false
var last_tip := ""
var delivery := false


func _ask_elara() -> void:
	if Director.busy or Game.transitioning:
		return
	if lvl.level_id == "village" and not Life.shopping().is_empty():
		var choice := await Director.say(["elara/default: " + Life.supper_hint(),
			["Read the recipe", "Show me the free share", "Lead me to the seller"]])
		if choice in [1, 2]:
			prefer_market = choice == 2
			_update_supper()
			return
	cookbook.open(lvl, "Recipe book", "Elara's recipes")


func _book_stand(point: Vector2) -> void:
	var stand := HomeLife._spot(lvl, point, "Elara's recipe book and directions", _ask_elara)
	stand.radius = 118
	var cover := Sprite2D.new()
	cover.texture = BookArt.icon(BookArt.RECIPE)
	cover.scale = Vector2.ONE * 0.38
	cover.position.y = -30
	stand.add_child(cover)


func install(room: Level) -> void:
	lvl = room
	sky = weather(Life.day())
	add_to_group("shared_day")
	if lvl.level_id == "village":
		_book_stand(lvl.marker("start") + Vector2(-180,120))
	if lvl.level_id == "home":
		_book_stand(Vector2(1750,2220))
		for i in (6 if Game.flag("garden_extension") else 3):
			_plot(i)
		_station(Vector2(1450,2220),"Our homestead","bundle",_menu)
		_station(Vector2(2700,2280),"Tend animals","egg",_animals)
		for kind in STOCK:
			if Game.flag("raise_"+kind):
				_spawn(kind)
		if not Game.flag("garden_welcome"):
			Game.set_flag("garden_welcome")
			UI.toast("Our garden is just south of the door. Use the supply bundle for tools and trips.")
	elif lvl.level_id in TRAILS and not Game.flag("hidden_"+lvl.level_id):
		var point := Vector2(1600,2900) if lvl.level_id == "forest_lake" else lvl.bounds.get_center()+Vector2(540,-390)
		_station(point,"Search together","purse",_find).add_to_group("forest_cache")
	_update_supper()
	if lvl.level_id in Heartwood.MAPS:
		global_position = lvl.camera.global_position
		z_index = 90
		_light()
		if wet(Life.day()):
			var rain := CPUParticles2D.new()
			rain.amount = 470 if sky == "Storm" else 230
			rain.local_coords = false
			var drop := GradientTexture2D.new()
			drop.width = 1
			drop.height = 8
			drop.gradient = Gradient.new()
			drop.gradient.colors = PackedColorArray([Color(1,1,1,0),Color.WHITE])
			drop.fill_to = Vector2(0,1)
			rain.texture = drop
			rain.angle_min = -10
			rain.angle_max = -10
			rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			rain.emission_rect_extents = Vector2(1650,1050)
			rain.gravity = Vector2(-140,980)
			rain.direction = Vector2(-0.2,1)
			rain.spread = 3
			rain.initial_velocity_min = 820
			rain.initial_velocity_max = 990
			rain.color = Color(0.8,0.92,1,0.42)
			rain.scale_amount_min = 1.4
			rain.scale_amount_max = 2.4
			add_child(rain)

func _process(delta: float) -> void:
	if not lvl or UI.menu_open() or Director.busy or Game.transitioning or not Life.free_time():
		return
	global_position = lvl.camera.global_position
	check_time -= delta
	if check_time <= 0:
		check_time = 0.25
		if not collecting and (supper_state != Life.supper_goal() or (lvl.level_id == "kitchen" and delivery != Life.has_delivery())):
			_update_supper()
	if lvl.level_id == "village" and last_tip != supper_state:
		last_tip = supper_state
		UI.toast("Elara: " + Life.supper_hint())
	seconds += delta
	if seconds < 5.0:
		return
	seconds -= 5.0
	var minutes := int(Game.flag("farm_minutes",420))
	if minutes < 1380:
		Game.set_flag("farm_minutes", minutes+10)
		if minutes+10 >= 720:
			get_tree().call_group("breakfast","set_enabled",false)
		if lvl.level_id in Heartwood.MAPS:
			_light()

func _update_supper() -> void:
	supper_state = Life.supper_goal()
	Life._roam_goal()
	for old in supper_points:
		if is_instance_valid(old):
			old.set_enabled(false)
			old.queue_free()
	supper_points.clear()
	var list := Life.shopping()
	if lvl.level_id == "home":
		if list.is_empty():
			Game.set_objective(lvl.marker("door"), "Head inside for supper")
		else:
			var trip := _station(Vector2(1260, 2770), "Visit Willowmere for dinner supplies", "bundle", _market_trip)
			supper_points.append(trip)
			Game.set_objective(trip.position, "Walk to Willowmere together")
	elif lvl.level_id == "living_room":
		Game.set_objective(Vector2(324,765) if list.is_empty() else Vector2(1035,1640), supper_state)
	elif lvl.level_id == "kitchen":
		delivery = Life.has_delivery()
		if delivery:
			Game.set_objective(Vector2(1430,1008), "Leave the ingredients we have on the kitchen desk")
		elif not list.is_empty():
			Game.set_objective(Vector2(315,655), supper_state)
		else:
			Game.set_objective(Vector2(700,1205) if Life.plated() else Vector2(1680,515), supper_state)
	elif lvl.level_id == "village":
		var back := _station(lvl.marker("start") + Vector2(170,120), "Return home together", "bundle", _return_home)
		supper_points.append(back)
		if list.is_empty():
			Game.set_objective(back.position, "Head home together")
			return
		# The communal baskets occupy the open trading lanes, away from shopkeepers.
		var lanes := [Vector2(1120, 1770), Vector2(1820, 1870), Vector2(2180, 1520), Vector2(1530, 2250)]
		var requirements: Array = HomeLife.RECIPES[Life.dinner()].need
		for i in requirements.size():
			var item: String = requirements[i][0][0]
			if item == "fish": item = "trout"
			if not list.has(item): continue
			var spot := _station(lanes[i], "Gather %s (free, %d needed)" % [Items.name_of(item).to_lower(), list[item]], item, _gather.bind(item))
			supper_points.append(spot)
		var next: String = list.keys()[0]
		if prefer_market:
			for merchant in Market.MERCHANTS.values():
				if next in merchant.sells:
					Game.set_objective(Heartwood.snap(lvl, merchant.stall), "Buy %s at %s" % [Items.name_of(next), merchant.shop])
					return
		Game.set_objective(supper_points[1].position, "Gather %s free or press H for directions" % Items.name_of(next).to_lower())


func _market_trip() -> void:
	if not Director.busy and not Game.transitioning:
		Game.goto_level("village", "start", 0.45)


func _return_home() -> void:
	if not Director.busy and not Game.transitioning:
		Game.goto_level("home", "door", 0.45)


func _gather(item: String) -> void:
	if collecting or Director.busy or Game.transitioning or not Life.shopping().has(item):
		return
	collecting = true
	await _pair(lvl.player.position + Vector2(0, -40))
	# The village share goes straight into the supper basket, never into
	# saleable inventory. Spend it only on today's meal.
	var basket: Dictionary = Game.flag("supper_basket", {}).duplicate()
	basket[item] = int(basket.get(item, 0)) + 1
	Game.set_flag("supper_basket", basket)
	Life.market_food(item)
	Audio.sfx("pickup", -5)
	_update_supper()
	Game.save_game()
	collecting = false


func _light() -> void:
	var hour := int(Game.flag("farm_minutes",420)) / 60
	if last_hour == hour:
		return
	var tone := Color.WHITE
	if hour >= 20: tone = Color(0.58,0.62,0.86)
	elif hour >= 17: tone = Life.DUSK_TINT
	elif hour < 10: tone = Life.MORNING_TINT
	if sky == "Mist": tone *= Color(0.86,0.95,1)
	if sky == "Rain": tone *= Color(0.83,0.87,0.98)
	if sky == "Storm": tone *= Color(0.72,0.76,0.91)
	lvl.set_tint(tone,0.1 if last_hour < 0 else 3.0)
	last_hour = hour

func _station(point: Vector2, title: String, icon: String, action: Callable) -> Interactable:
	var it := HomeLife._spot(lvl,point,title,action)
	it.radius = 124
	var shadow := Sprite2D.new()
	shadow.texture = FX.soft_tex()
	shadow.scale = Vector2(0.75,0.25)
	shadow.modulate = Color(0.07,0.09,0.16,0.45)
	it.add_child(shadow)
	if icon == "egg":
		_picture(it,"bundle",105)
		_picture(it,"egg",37).position = Vector2(32,-10)
	else:
		_picture(it,icon,88)
	return it

func _picture(it: Interactable, id: String, width: float) -> Sprite2D:
	var art := Sprite2D.new()
	art.texture = Items.icon(id)
	art.scale = Vector2.ONE * width / art.texture.get_width()
	art.position.y = -18
	it.add_child(art)
	return art

func _plot(i: int) -> void:
	var key := "garden_%d" % i
	var bed: Dictionary = Game.flag(key,{})
	var pos := Vector2(1780 + (i%3)*192,2270 + (i/3)*185)
	var title := "Till soil together"
	if bed.has("crop"):
		var ready := int(bed.age) >= int(DAYS[bed.crop])
		var watered := wet(Life.day()) or int(bed.get("water",0)) == Life.day()
		title = ("Harvest " if ready else ("Check " if watered else "Water ")) + Items.name_of(bed.crop)
	elif bed.has("tilled"):
		title = "Sow seeds"
	var it := HomeLife._spot(lvl,pos,title,func(): pass)
	it.radius = 116
	it.add_to_group("garden_bed")
	var soil := _picture(it, "mound", 145)
	if bed.is_empty(): soil.modulate = Color(0.78,0.92,0.63,0.76)
	if bed.has("crop"):
		if wet(Life.day()) or int(bed.get("water",0)) == Life.day():
			soil.modulate = Color(0.6,0.66,0.84)
		var ripe := int(bed.age) >= int(DAYS[bed.crop])
		var plant := _picture(it,bed.crop if ripe else "seedling",86 if ripe else 43+14*int(bed.age))
		plant.position.y = -35
	it.interacted.connect(func(_by): _work(i,it))

func _pair(at: Vector2) -> void:
	await Director.begin(false)
	var side := -1 if lvl.player.position.x >= at.x else 1
	await Director.walk(lvl.buddy,at+Vector2(side*86,46),430)
	lvl.player.face(at-lvl.player.position)
	lvl.buddy.face(at-lvl.buddy.position)
	FX.hit_spark(at,Color(1,0.84,0.48),false)
	await Director.wait(0.25)
	lvl.buddy.reset_trail()
	await Director.end()

func _work(i: int, it: Interactable) -> void:
	if Director.busy or not it.enabled: return
	var key := "garden_%d" % i
	var bed: Dictionary = Game.flag(key,{})
	var msg := ""
	if bed.is_empty():
		bed.tilled = true
		msg = "Knate dug the bed. Elara cleared the stones. Choose seeds here."
	elif not bed.has("crop"):
		var choice := await Director.say([["Carrots • free • 1 night","Tomatoes • 1 coin • 2 nights","Cabbage • 2 coins • 3 nights","Later"]])
		if choice < 0 or choice > 2: return
		if not Game.spend_coins(choice):
			UI.toast("We need more coins. Carrot seeds are free.")
			return
		bed = {"crop":DAYS.keys()[choice],"age":0}
		msg = "Seeds tucked in. " + ("Rain waters them today." if wet(Life.day()) else "Water this bed today.")
	elif int(bed.age) >= int(DAYS[bed.crop]):
		var amount := int(DAYS[bed.crop])+1
		Game.add_item(bed.crop,amount)
		msg = "Picked together • %d × %s" % [amount,Items.name_of(bed.crop)]
		bed = {"tilled":true}
	elif wet(Life.day()) or int(bed.get("water",0)) == Life.day():
		UI.toast("Watered • %d more nights to harvest" % (int(DAYS[bed.crop])-int(bed.age)))
		return
	else:
		bed.water = Life.day()
		Audio.sfx("splash",-9)
		msg = "Knate filled the can. Elara watered the roots."
	Game.set_flag(key,bed)
	it.enabled = false
	await _pair(it.global_position)
	it.queue_free()
	_plot(i)
	UI.toast(msg)
	Game.save_game()

func _spawn(kind: String) -> void:
	var pet := Critter.new()
	pet.kind = kind
	pet.area = Rect2(2510+STOCK.keys().find(kind)*180,2360,105,210)
	pet.position = Vector2(2560+STOCK.keys().find(kind)*180,2460)
	lvl.world.add_child(pet)

func _animals() -> void:
	var labels := []
	for kind in STOCK:
		labels.append(("Care for "+kind) if Game.flag("raise_"+kind) else "Adopt %s • %d coins" % [kind,STOCK[kind][0]])
	labels.append("Later")
	var n := await Director.say([labels])
	if n < 0 or n > 2: return
	var kind: String = STOCK.keys()[n]
	if not Game.flag("raise_"+kind):
		if not Game.spend_coins(STOCK[kind][0]):
			UI.toast("We need more coins.")
			return
		Game.set_flag("raise_"+kind)
		_spawn(kind)
	if int(Game.flag("fed_"+kind,0)) == Life.day():
		UI.toast("Already fed and brushed today.")
		return
	await _pair(Vector2(2700,2280))
	Game.set_flag("fed_"+kind,Life.day())
	var product: String = STOCK[kind][1]
	Game.add_item(product)
	Audio.sfx(kind+"_baa" if kind=="sheep" else ("cow_moo" if kind=="cow" else "chicken_cluck"),-8)
	UI.toast("Elara fed the %s. Knate cleaned up. +1 %s" % [kind,Items.name_of(product)])
	Game.save_game()

func _menu() -> void:
	var choice := await Director.say([["Tools & garden • %d coins" % Game.coins,"Walk together","Share a quiet moment","Ask Elara about supper","Stay here"]])
	match choice:
		3:
			await _ask_elara()
		0:
			var option := await Director.say([["Three extra beds • 12 coins" if not Game.flag("garden_extension") else "Six garden beds ✓","Reinforced rods • 15 coins" if not Game.flag("rod_pair") else "Reinforced rods ✓","Bait for 5 casts • 3 coins","Later"]])
			if option < 0 or option > 2: return
			var key: String = ["garden_extension","rod_pair","bait_count"][option]
			if option != 2 and Game.flag(key): return
			if not Game.spend_coins([12,15,3][option]):
				UI.toast("We need more coins.")
				return
			if option == 2:
				Game.set_flag(key,int(Game.flag(key,0))+5)
			else:
				Game.set_flag(key)
			if option == 0:
				for i in range(3,6): _plot(i)
			Audio.sfx("chime")
			UI.toast(["Three new beds ready","Bigger fishing zone for both","Bait used automatically on free casts"][option])
		1:
			var trip := await Director.say([["Willowmere market","Forest Lake","Bramble Maze","Stay here"]])
			if trip >= 0 and trip < 3:
				Game.goto_level(["village","forest_lake","maze"][trip],"start")
			return
		2:
			if int(Game.flag("quiet_day",0)) == Life.day():
				UI.toast("We shared a moment today. Bond • %d" % int(Game.flag("closeness",0)))
				return
			await Director.begin(false)
			lvl.player.face(lvl.buddy)
			lvl.buddy.face(lvl.player)
			var bond := int(Game.flag("closeness",0))+1
			var memories := [
				["knate/grin: You left a space between the carrots.","elara/happy: That's where your boots always end up."],
				["elara/default: What do you miss most about home?","knate/thinking: Hearing someone else moving around before I'm awake.","elara/happy: I'll stop trying to be quiet, then."],
				["knate/grin: You've got soil on your nose.","elara/laugh: And now you do too."],
				["elara/happy: Do you remember the first meal we shared?","knate/grin: I remember thinking I wanted to stay for breakfast."]]
			if bond >= 5 and not Game.flag("hand_choice"):
				var hold := await Director.say(["elara/default: Your hands are cold.",["Take her hand","Offer her your gloves"]])
				Game.set_flag("hand_choice",true)
				Game.set_flag("held_hands",hold == 0)
				await Director.say(["elara/happy: Let's stay here a little longer."])
			else:
				await Director.say(memories[(bond-1)%memories.size()])
			Game.set_flag("quiet_day",Life.day())
			Game.set_flag("closeness",bond)
			await Director.end()
			UI.toast("Bond • %d" % bond)
	Game.save_game()

func _find() -> void:
	var key := "hidden_"+lvl.level_id
	if Game.flag(key): return
	await _pair(lvl.player.position+Vector2(0,-45))
	get_tree().call_group("forest_cache","queue_free")
	Game.set_flag(key)
	Game.add_coins(6)
	Game.add_item("honey_jar")
	UI.toast("Knate spotted a cache. Elara opened it. +6 coins and honey")
	Game.save_game()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_H):
		return
	if not lvl or not Life.free_time() or Game.transitioning or Director.busy or UI.menu_open() or not lvl.player.controls_enabled:
		return
	get_viewport().set_input_as_handled()
	if lvl.level_id == "home":
		await _menu()
	else:
		var choice := await Director.say([["Walk home together", "Ask Elara about supper", "Keep exploring"]])
		if choice == 1:
			await _ask_elara()
			return
		if choice != 0:
			return
		Game.goto_level("home","cook",0.45)
