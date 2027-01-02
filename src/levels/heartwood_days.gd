extends Node
## Story activities. Only the current objective is spawned.
## Save simple step indices so returning through another map is safe.
const ROUTES := {
	1: [
		["home", Vector2(2490, 1880), "Share the warm bread", "honey_bread"],
		["home", Vector2(1300, 2800), "Plan your first trip", "feather"]],
	3: [
		["kitchen", Vector2(1280, 780), "Take two breakfast bowls", "honey_pancakes"],
		["home", Vector2(2720, 1850), "Set the breakfast table", "honey_pancakes"]],
	10: [
		["forest_farm", Vector2(1720, 2620), "Pack three baskets", "bundle"],
		["forest_east", Vector2(3590, 1720), "Deliver to the neighbours", "bundle"],
		["forest_south", Vector2(2140, 2090), "Feed Thorn's hens", "bundle"],
		["village", Vector2(1820, 1870), "Stock the market stall", "bundle"],
		["home", Vector2(2410, 1830), "Open the thank-you basket", "honey_bread"]],
	15: [
		["home", Vector2(1050, 2350), "Split dry kindling", "firewood"],
		["home", Vector2(3000, 2080), "Pick tender herbs", "herb"],
		["kitchen", Vector2(1770, 920), "Clean the fish from the pantry", "trout"],
		["kitchen", Vector2(1450, 580), "Cook both sides", "fish_pie"]],
	30: [
		["home", Vector2(2490, 1880), "Peel an apple", "apple"],
		["living_room", Vector2(1370, 625), "Examine the Grimoire", "feather"]],
	40: [
		["forest_bridge", Vector2(820, 1080), "Gather fallen flowers", "flower_pink"],
		["village", Vector2(1380, 1950), "Lay out the honey cakes", "honey_cake"],
		["village", Vector2(2090, 1670), "String up the garland", "ribbon"],
		["village", Vector2(1660, 1410), "Play The Waiting Tree", "flower_gold"]],
	51: [
		["home", Vector2(2110, 2080), "Choose a bench site", "sapling"],
		["forest_south", Vector2(2130, 2060), "Collect Thorn's offcuts", "firewood"],
		["home", Vector2.ZERO, "Fit the bench supports", "firewood"]]
}

var lvl: Level
var date: int
var index: int

func install(level: Level) -> void:
	lvl = level
	date = Life.day()
	index = int(Game.flag("activity_%d" % date, 0))
	if lvl.level_id == "home" and Game.flag("bench_started"):
		_bench()
		if Game.story_mode() and Game.flag("abducted"):
			if not Game.flag("glade_farewell"):
				await Life.farewell(lvl)
			var gate := HomeLife._spot(lvl, lvl.marker("gate"), "Leave for Willowmere", func():
				Game.goto_level("village", "start"))
			gate.add_to_group("rescue_departure")
			Quests.set_text("rescue","Leave through the garden gate for Willowmere.")
			Game.set_objective(gate.global_position)
	if (lvl.level_id == "forest_farm" and int(Game.flag("paddy_rows",0)) > 0) or (date == 2 and Life.pending() and Game.flag("morning_2")):
		var planting = preload("res://src/levels/paddy_day.gd").new()
		add_child(planting)
		planting.install(lvl)
		if date == 2 and Life.pending(): return
	if Life.pending() and date in ROUTES and Game.flag("morning_%d" % date):
		if Game.story_mode():
			if date == 40 and index == 1 and not Game.flag("festival_fruit"):
				if lvl.level_id != "forest_lake":
					Game.goto_level("forest_lake","start",0.65)
					return
				Quests.set_text("roam","Shake a tree and pick up any fruit for the festival cakes.")
				var nearest := INF
				for item in get_tree().get_nodes_in_group("interactables"):
					if item.enabled and (item.prompt == "Shake tree" or item.prompt.begins_with("Pick up ")):
						var distance := lvl.player.global_position.distance_to(item.global_position)
						if distance < nearest:
							nearest = distance
							Game.set_objective(item.global_position)
				return
			var destination: String = ROUTES[date][index][0]
			if lvl.level_id != destination:
				Game.goto_level(destination,"start",0.65)
				return
		_guide()

func _site() -> Vector2:
	return Vector2(3310, 1850) if Game.flag("bench_hedge") else Vector2(1910, 2150)

func _guide() -> void:
	var step: Array = ROUTES[date][index]
	var target: String = step[0]
	var hint := "%s • %s" % [step[2], Game.LEVEL_NAMES[target]]
	if Game.story_mode() and date == 1 and index == 1:
		hint = "Look back at the glade from the garden gate."
	Quests.set_text("roam", hint)
	Game.set_objective(null)
	if lvl.level_id == target:
		var spot := Heartwood.glow_item(lvl, step[3], _site() if step[1] == Vector2.ZERO else step[1], "", "", step[2])
		if date == 30 and index == 1:
			var book := spot.get_parent().get_child(0) as Sprite2D
			if Game.flag("grimoire_in_safe"):
				book.hide()
				spot.prompt = "Unlock the safe"
			else:
				book.texture = preload("res://assets/props/grimoire_closed.png")
				book.scale = Vector2.ONE * 82.0 / book.texture.get_width()
		if Game.story_mode() and date == 1 and index == 1:
			spot.prompt = "Look back at the glade"
		spot.add_to_group("day_activity")
		spot.interacted.connect(_act)
		Game.set_objective(spot.global_position, spot.prompt)
		return
	var inside := target in ["living_room", "kitchen"]
	match lvl.level_id:
		"kitchen": Game.set_objective(Vector2(315,655))
		"living_room": Game.set_objective(Vector2(324,765) if inside else Vector2(1035,1640))
		_:
			if inside and lvl.level_id == "home":
				Game.set_objective(lvl.marker("door"))
			else:
				var hop := Heartwood._first_hop(lvl.level_id, "home" if inside else target)
				for ex in Heartwood._exits_to(lvl, hop):
					if ex.enabled:
						Game.set_objective(ex.global_position)
						break

func _act(_by: Node) -> void:
	await Director.begin(false)
	match date:
		1:
			if index == 0:
				await Director.pan(lvl.marker("gate"), 1.3, 0.85)
				await Director.say(["elara/happy: Come to the garden gate. Look back when you get there."])
			else:
				if Game.story_mode():
					await Director.pan(lvl.marker("cook"),1.4,0.83)
					var answer := await Director.say(["elara/default: What do you see?", ["A place to stay", "Someone who helped me"]])
					Game.set_flag("first_thanks", answer == 1)
					await Director.say(["knate/happy: You. Thanks for coming to find me." if answer == 1 else "knate/happy: Somewhere I can sleep without a sword in my hand.", "elara/laugh: Tomorrow we'll get our feet muddy."])
				else:
					var choice := await Director.say(["knate/thinking: Where should we start?", ["Find work in Willowmere", "Visit the farm", "Stay in the garden"]])
					if choice in [0,1]:
						var dest: String = ["village","forest_farm"][choice]
						for ex in Heartwood._exits_to(lvl, Heartwood._first_hop("home", dest)):
							Game.set_objective(ex.global_position)
							break
						UI.toast("Follow the path towards " + Game.LEVEL_NAMES[dest])
		3:
			if index == 1:
				var seat := await Director.say(["knate/thinking: Where does her bowl go?", ["Beside mine", "Across from mine"]])
				Game.set_flag("sat_together",seat == 0)
				await lvl.call("breakfast",true,seat == 0)
				await Director.say(["elara/default: Those were my parents' bowls. I haven't used both in years."] + Life._home_lines(3))
		10:
			if index == 0:
				await Director.say(["elara/default: Bread for the families, grain for the hens, apples for the market. Remember?"])
			elif index < 4:
				var goods := ["Bread", "Grain", "Apples"]
				while true:
					var picked := await Director.say(["knate/thinking: Which basket goes here?", goods])
					if picked == index - 1:
						_prop(["honey_bread","rice_seed","apple"][picked], lvl.player.global_position + Vector2(70,-30))
						UI.toast("Delivered %d of 3" % index)
						break
					await Director.say(["elara/laugh: Bread for our neighbours, grain for the hens, apples for the stall."])
			else:
				Game.add_item("honey_bread")
				await Director.say(["knate/happy: They wrote my name on it.", "elara/happy: Told you they knew it."])
		15:
			if index == 2:
				await Director.say(["elara/default: Scales first, then rub the herbs into the skin. Keep the pan moving."])
			if index == 3:
				await Life.timing(lvl, ["Flip the fish","Lift it off the heat"])
				Game.add_item("fish_pie")
				await Director.say(["knate/grin: Look. Gold on both sides."])
				_pulse()
				await Director.say(["narrator: A violet glimmer escapes the clasp of the book, then fades."])
		30:
			if index == 0:
				await _memory()
			else:
				if Game.flag("grimoire_in_safe"):
					await preload("res://src/levels/somewhere_safe.gd").retrieve(lvl)
				_pulse()
				await Director.say(["narrator: Knate turns the pages. Every one is blank.", "elara/default: Tell me about the apple.", "knate/happy: He could take the whole peel off in one piece. Almost every time."])
		40:
			if Game.story_mode() and index == 0:
				await Director.say(["elara/excited: One last stop on the way to market. You pick the fruit for the cakes!"])
			if Game.story_mode() and index == 1:
				var filling := str(Game.flag("festival_fruit","mango"))
				Game.remove_item(filling)
				await Director.say(["knate/grin: Honey and %s. Save one for me." % filling, "elara/laugh: You already ate two!"])
			if index == 2:
				for i in 9:
					_prop(["flower_blue","flower_gold","flower_pink"][i%3], lvl.player.global_position + Vector2((i-4)*48,-220+48*sin(i*PI/8)))
					await Director.wait(0.09)
			if index == 3:
				await _flowers()
				await Director.say(Life._home_lines(40))
		51:
			if index == 0:
				var site := await Director.say(["elara/thinking: Where will we sit?", ["By the door", "Beside the hedge"]])
				Game.set_flag("bench_hedge", site == 1)
				await Director.pan(_site(), 0.9)
			if index == 2:
				await Life.timing(lvl, ["Seat the left joint","Seat the right joint"])
				Game.set_flag("bench_started")
				_bench()
				await Director.say(["knate/happy: Just the seat left. I'll finish it tomorrow."])
	index += 1
	Game.set_flag("activity_%d" % date, index)
	if index == ROUTES[date].size():
		await Director.end()
		Life.next_scene()
		return
	if Game.story_mode():
		var next_map: String = ROUTES[date][index][0]
		if date == 40 and index == 1: next_map = "forest_lake"
		if next_map != lvl.level_id:
			await Director.end()
			Game.goto_level(next_map, "start", 0.65)
			return
	_guide()
	await Director.end()
	Game.save_game()

func _pulse() -> void:
	Audio.sfx("heartbeat")
	FX.ring(lvl.player.global_position, 180, Color("c592ff"), 0.8)

func _prop(icon: String, pos: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(Heartwood.ART + icon + ".png")
	sprite.position = pos
	sprite.z_index = 2
	lvl.world.add_child(sprite)
	return sprite

func _bench() -> void:
	var base := Heartwood.snap(lvl, _site(), 20)
	for offset in [-55,55]:
		var end := Sprite2D.new()
		end.texture = preload("res://assets/props/castle_front/bench_south_left.png")
		end.region_enabled = true
		end.region_rect = Rect2(0,0,62,end.texture.get_height())
		end.flip_h = offset > 0
		end.scale = Vector2.ONE * 0.49
		end.position = base + Vector2(offset,-24)
		lvl.world.add_child(end)
	var brace := Sprite2D.new()
	brace.texture = preload("res://assets/ui/map/plank.png")
	brace.scale = Vector2(118.0,14.0) / brace.texture.get_size()
	brace.position = base + Vector2(0,-22)
	brace.modulate = Color("b37b77")
	lvl.world.add_child(brace)
	if Game.flag("abducted"):
		HomeLife._spot(lvl, base, "Look at the unfinished bench", func():
			await Director.say(["knate/worried: I told her I'd finish it tomorrow."]))

func _memory() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var art := TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page := AtlasTexture.new()
	page.atlas = load("res://assets/ui/palace_storyboard.png")
	var tile := page.atlas.get_size() / Vector2(2,3)
	page.region = Rect2(Vector2(4,5),tile-Vector2(8,10))
	art.texture = page
	art.modulate.a = 0
	await create_tween().tween_property(art,"modulate:a",1.0,0.6).finished
	await Director.say(Life._home_lines(30).slice(0,2))
	await create_tween().tween_property(art,"modulate:a",0.0,0.45).finished
	layer.queue_free()

func _flowers() -> void:
	var colors := ["Blue","Gold","Pink"]
	var order := [2,0,1,0]
	await Director.say(["elara/happy: The children play my mother's song with flowers. Watch, then copy the order."])
	while true:
		for i in order:
			var blossom := _prop("flower_" + colors[i].to_lower(), lvl.player.global_position + Vector2(0,-180))
			UI.toast(colors[i])
			await Director.wait(0.85)
			blossom.queue_free()
		var correct := 0
		for i in order:
			if await Director.say(["knate/thinking: Flower %d of 4…" % (correct+1), colors]) != i:
				await Director.say(["elara/happy: I'll show you again. Pink, blue, gold, blue."])
				break
			correct += 1
		if correct == order.size():
			FX.ambient("petals", lvl.camera)
			return
