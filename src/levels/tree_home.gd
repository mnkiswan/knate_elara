extends Level
## Both rooms use the original paintings at 1:1 scale.
const PieKitchen := preload("res://src/ui/kitchen_prep.gd")
const Seats := preload("res://src/world/seated_pair.gd")
const Menu := preload("res://src/ui/house_menu.gd")
var menu := Menu.new()
var props: Node2D
var _setting: Node2D
var places := {}
const FIRST_STOCK := {"flour": 2, "egg": 2, "trout": 1, "berries": 3, "honey_jar": 2}
const SUPPER_SPOTS := {"flour": Vector2(1441, 571), "egg": Vector2(1441, 677),
	"trout": Vector2(1987, 568), "berries": Vector2(1987, 675), "honey_jar": Vector2(1987, 790)}
var shelf_items := {}
var gathered := {}
var recipe_strip: CanvasLayer
var ingredient_labels := {}


func _story_supper() -> bool:
	return level_id == "kitchen" and (Game.flag("first_supper","") == "cook" or (Life.active() and Life.step()=="evening") or (Game.flag("life_over") and not Game.flag("abducted")))


func _first_night_stage() -> String:
	return str(Game.flag("first_supper", "")) if arrival_wind() else ""


const Shelter := preload("res://src/levels/somewhere_safe.gd")

func _party() -> Array:
	if Game.flag("life_over"):
		return super._party()
	return ["knate", ""] if Game.flag("abducted") else ["knate", "elara"]


func _setup() -> void:
	if level_id == "living_room":
		Shelter.place_safe(self)
		if Game.flag("bedtime_day",0) != 0:
			set_tint(Color(0.85,0.73,0.72),0.01)
			return
	if level_id == "living_room" and _first_night_stage() in ["arrival", "cook", "rest"]:
		refresh_house()
		return
	if _story_supper():
		if _first_night_stage() == "cook" and not Game.flag("elara_stocked"):
			for id in FIRST_STOCK:
				Game.set_flag("pantry_" + id, HomeLife.stored(id) + FIRST_STOCK[id])
			Game.set_flag("elara_stocked")
		refresh_house()
		return
	if level_id == "living_room":
		_point(Vector2(733, 739), "Tonight's plans" if Life.ongoing() else "Sleep", sleep, 202)
		if Life.day() == 52 and Life.pending():
			Game.set_objective(Vector2(324,765))
		if Life.free_time():
			_point(Vector2(1280,1135),"Sit together",_rest,172)
		_place("Wall shelf", Vector2(1138, 248), Vector2(1150, 488), 96)
		_place("Bedside stool", Vector2(938, 478), Vector2(958, 571), 78)
		_place("Dining table", Vector2(1590, 1104), Vector2(1650, 1150), 105)
		_place("Window seat", Vector2(153, 1035), Vector2(223, 1110), 112)
		if buddy:
			_point(Vector2(1430, 1290), "Give a gift", HomeLife.gift_menu, 138)
	else:
		_point(Vector2(1680, 515), "Cook", _use_stove, 170)
		_point(Vector2(1904, 780), "Pantry & groceries", func(): menu.open(self, "Kitchen pantry"), 170)
		if Life.free_time():
			_point(Vector2(1430, 1008), "Kitchen desk - lay out supper", _use_desk, 178)
			_point(Vector2(1340, 605), "Kitchen desk - lay out supper", _use_desk, 148)
		else:
			_point(Vector2(1430, 1008), "Pantry & groceries", func(): menu.open(self, "Kitchen pantry"), 178)
		_point(Vector2(700,1205), "Dinner together" if Life.free_time() else "Serve a meal", _dinner_table, 180)
		if Life.free_time():
			_point(Vector2(553,980), "Dinner together", _dinner_table, 175)
			_point(Vector2(553,1370), "Dinner together", _dinner_table, 175)
		_place("Kitchen table", Vector2(365, 1145), Vector2(352, 1314), 94)
		if not Life.free_time(): _place("Kitchen counter", Vector2(1432, 505), Vector2(1340, 605), 110)
		_place("Window ledge", Vector2(1103, 336), Vector2(1103, 467), 80)
		_place("Breakfast nook", Vector2(507, 1553), Vector2(530, 1505), 119)
	refresh_house()


func _point(at: Vector2, title: String, callback: Callable, reach := 150) -> void:
	var it := Interactable.new()
	it.prompt = title
	it.prompt_height = 110
	it.radius = reach
	it.interacted.connect(func(_by):
		if not Director.busy and not Game.transitioning:
			callback.call())
	add_actor(it, at)


func _place(place: String, at: Vector2, stand: Vector2, width: int) -> void:
	places[place] = [at, width]
	_point(stand, "Decorate • " + place, func(): menu.open(self, "Decorate", place), 140)


func _prop(tex: Texture2D, at: Vector2, width: float) -> Sprite2D:
	var art := Sprite2D.new()
	art.texture = tex
	art.position = at
	art.scale = Vector2.ONE * width / tex.get_width()
	props.add_child(art)
	return art


func _light(at: Vector2, width: float) -> void:
	var glow := _prop(FX.soft_tex(), at, width)
	glow.modulate = Color(1, 0.63, 0.23, 0.38)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = mat
	var t := glow.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	t.tween_property(glow, "modulate:a", 0.58, 0.52)
	t.tween_property(glow, "modulate:a", 0.32, 0.79)


func refresh_house() -> void:
	if props:
		props.free()
	props = Node2D.new()
	props.z_index = -5
	add_child(props)
	var decor: Dictionary = Game.flag("home_decor", {})
	for place in places:
		if decor.has(place):
			var index := int(decor[place])
			var at: Vector2 = places[place][0]
			_prop(Items.house_icon(8 + index), at, places[place][1])
			if index == 1:
				_light(at, 280)
	if level_id != "kitchen":
		return
	if Life.plated():
		if Life.dinner() == "fish_pie":
			_set_pie_table()
		else:
			for x in [391,555]:
				_prop(PieKitchen.Supper.texture(Life.dinner()),Vector2(x,_plate_y(x)),PieKitchen.Supper.width(Life.dinner())).add_to_group("supper_dishes")
	_light(Vector2(1680, 389), 335)
	_prop(Items.house_icon(6), Vector2(1675, 367), 134)
	_prop(Items.house_icon(7), Vector2(1990, 445), 138)
	shelf_items.clear()
	if _first_night_stage() == "cook":
		for id in SUPPER_SPOTS:
			if HomeLife.stored(id) > 0:
				shelf_items[id] = _prop(Items.icon(id), SUPPER_SPOTS[id], 86)
		return
	var x := 1435
	for id in ["rice", "flour"]:
		if HomeLife.stored(id) > 0:
			_prop(Items.icon(id), Vector2(x, 851), 103)
		x += 122
	var y := 562
	for id in Items.DB:
		if HomeLife.stored(id) > 0 and id not in ["rice","flour"]:
			_prop(Items.icon(id), Vector2(1985, y), 82)
			y += 94
			if y > 800:
				break
	if Life.free_time():
		var desk := Life.desk()
		var row := 0
		# JSON sorts dictionary keys. Keep the same positions through reloads
		# and when the cooking animation takes over from the desk.
		var order := []
		for part in HomeLife.RECIPES[Life.dinner()].need:
			for food in part[0]:
				if desk.has(food):
					order.append(food)
		for id in order:
			var item := _prop(Items.icon(id), Vector2(1434, 701 - 72 * row), 68)
			item.name = "Portion_" + id
			if int(desk[id]) > 1:
				var count := ThemeBuilder.label(str(int(desk[id])), 22, Color.WHITE, null, 5)
				count.position = Vector2(12, 4)
				count.mouse_filter = Control.MOUSE_FILTER_IGNORE
				item.add_child(count)
			row += 1


func _use_desk() -> void:
	if Life.plated():
		UI.toast(Life.supper_hint())
		return
	var added := HomeLife.stage_supper()
	if not added.is_empty():
		refresh_house()
		player.face(Vector2.UP if player.position.y > 900 else Vector2.RIGHT)
		Audio.sfx("rustle", -6)
		var motion := props.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		var delay := 0.0
		for id in added:
			var item := props.get_node("Portion_" + id) as Sprite2D
			motion.tween_property(item, "position", item.position, 0.28).from(item.position + Vector2(-18, -24)).set_delay(delay)
			delay += 0.09
		Game.save_game()
	await Director.say(["elara/default: " + Life.supper_hint()])
	if not HomeLife.can_cook(Life.dinner()) and is_inside_tree():
		menu.open(self, "Recipe book", "Elara's recipes")


func _use_stove() -> void:
	if Life.free_time() and not Life.plated():
		if HomeLife.can_cook(Life.dinner()):
			await cooked(Life.dinner())
		else:
			await Director.say(["elara/default: " + Life.supper_hint()])
		return
	menu.open(self, "Cook")


func cooked(id: String) -> void:
	if not HomeLife.can_cook(id) or Director.busy:
		return
	var tonight := Life.free_time() and id == Life.dinner() and not Life.plated()
	await Director.begin(false)
	var prep := preload("res://src/ui/kitchen_prep.gd").new()
	add_child(prep)
	if not await prep.play(id) or not HomeLife.cook(id):
		refresh_house()
		await Director.end()
		return
	refresh_house()
	player.face(Vector2.UP)
	Audio.sfx("chime", -5.0)
	var dishes := get_tree().get_nodes_in_group("supper_dishes") if tonight else []
	var packed: Sprite2D
	if not tonight:
		packed = _prop(Items.icon(id), Vector2(1432, 720) if id == "fruit_salad" else Vector2(1675, 399), 101)
		dishes.append(packed)
	for dish in dishes:
		var pop := dish.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pop.tween_property(dish, "scale", dish.scale, 0.38).from(dish.scale * 0.75)
	await Director.wait(0.38)
	if buddy:
		await Director.say(HomeLife.RECIPES[id].lines)
	else:
		await Director.say(["narrator: The smell of " + Items.name_of(id).to_lower() + " fills the quiet kitchen."])
	if packed: packed.queue_free()
	await Director.end()
	Game.save_game()
	UI.toast(Life.supper_goal() if tonight else Items.name_of(id) + " packed. Serve it at the kitchen table or store it in the pantry.")


func _dinner_table() -> void:
	if Director.busy: return
	if not Life.free_time():
		menu.open(self,"Dining table")
		return
	if not Life.plated():
		UI.toast(Life.supper_goal())
		if await Director.say([["Keep preparing supper", "Serve a snack"]]) == 1:
			menu.open(self,"Dining table")
		return
	var today := Life.day()
	if await Director.say([["Stay a little longer", "Share %s and end Day %d" % [Items.name_of(Life.dinner()),today]]]) != 1:
		return
	await Director.begin(false)
	buddy.scripted = true
	buddy.velocity = Vector2.ZERO
	await _seat_pair(Life.dinner(), true)
	player.heal(player.max_hp)
	buddy.heal(buddy.max_hp)
	Game.refill_flasks()
	Game.set_flag("closeness",int(Game.flag("closeness",0))+1)
	if today == 2:
		await Director.say([
			"knate/default: I kept looking back at that first row. I thought the current would pull it loose.",
			"elara/default: It was still standing when we left.",
			"knate/thinking: Will you take me back when it turns gold?",
			"elara/happy: Of course. You'll want to see how crooked your first row was.",
			"knate/grin: Our first row. Pass me the crispy bits.",
		])
	elif today in Life.OUTINGS:
		await Director.say(Life._evening_lines(today))
	elif today == Life.LAST_DAY:
		Game.set_flag("story_day_52")
		Game.set_flag("life_over")
		Quests.complete("roam")
		await _montage()
		Audio.sfx("heartbeat")
		await Director.say(["knate/worried: Did you hear that? Outside, by the gate.","elara/default: Wait. I'm coming with you."])
		Game.goto_level("home","door")
		return
	await UI.fade_out(0.55)
	Game.set_flag("bedtime_day",today)
	Game.goto_level("living_room","stairs",0.1)


func serve(id: String) -> void:
	await Director.begin(false)
	var origin := player.position
	var partner := buddy.position if buddy else Vector2.ZERO
	await _seat_pair(id)
	player.heal(Items.heal(id))
	if buddy:
		buddy.heal(Items.heal(id))
		Game.set_flag("closeness", int(Game.flag("closeness", 0)) + 1)
		Game.save_game()
	Audio.sfx("chime", -6.0)
	await Director.say(["narrator: " + Items.name_of(id) + (" for two. They linger over the last bite." if buddy else " for one. The spare chair stays by the fire.")])
	await UI.fade_out(0.25)
	_setting.queue_free()
	player.position = origin
	if buddy:
		buddy.position = partner
		buddy.scripted = false
		buddy.reset_trail()
	camera.zoom = Vector2.ONE * camera_zoom
	camera.follow = true
	camera.snap_to_target()
	await UI.fade_in(0.25)
	UI.hud_visible(true)
	await Director.end()
	Game.save_game()


func sleep() -> void:
	if Life.ongoing():
		UI.toast(Life.supper_goal() if Life.free_time() else "Finish today's plans together first.")
		return
	if Game.story_mode() and not Life.ongoing():
		UI.toast("The next day begins as the story unfolds.")
		return
	var options := ["Sleep until morning","Stay up"]
	var choice := await Director.say([options])
	if choice < 0 or choice == options.size() - 1:
		return
	await Director.begin(false)
	UI.hud_visible(false)
	await _overnight()
	if Jobs.available() and not Jobs.active("home_cook") and not Jobs.done("home_cook"):
		Jobs.take("home_cook")
	Game.next_spawn = "morning"
	Game.save_game()
	UI.hud_visible(true)
	await Director.end()
	UI.toast("Day %d • Good morning!" % Jobs.day())


# Only one story interaction is available at a time. Let the player lead
# between rooms and stations, and take over only for the shared actions.
func _approach(at: Vector2, title: String, reach: float) -> void:
	var spot := Interactable.new()
	spot.one_shot = true
	spot.prompt = title
	spot.radius = reach
	spot.prompt_height = 105
	add_actor(spot, at)
	Game.set_objective(at, title)
	await spot.interacted
	spot.queue_free()
	Game.set_objective(null)


func _downstairs(rest: bool) -> void:
	set_tint(Color(0.98, 0.85, 0.76), 0.3)
	await Director.begin()
	player.face(buddy)
	buddy.face(player)
	if not rest:
		var arrival := Shelter.new()
		add_child(arrival)
		arrival.setup(self)
		await arrival.shelter()
		await Director.end()
		Game.set_flag("first_supper","cook")
		Game.set_objective(Vector2(324,765),"Head upstairs together")
		return
	await Director.say([
		"elara/default: The bed by the stairs is yours, Knate. You can stay as long as you like.",
		"knate/default: I’d like that. I’ll leave the list on the table.",
		"elara/default: I’ll leave the lamp lit. Goodnight, Knate.",
		"knate/default: Goodnight, Elara.",
	])
	await _overnight(1)


func _overnight(after_day := 0) -> void:
	var night := preload("res://src/levels/home_night.gd").new()
	add_child(night)
	await night.play(self,after_day)
	night.queue_free()
	if after_day > 0:
		var spawn := "door" if after_day == 1 else ("start" if Life.active() else "cook")
		Game.goto_level("home",spawn,0.45)


func _supper_list() -> void:
	recipe_strip = CanvasLayer.new()
	recipe_strip.layer = 32
	add_child(recipe_strip)
	var center := CenterContainer.new()
	recipe_strip.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	center.offset_top = -162
	center.offset_bottom = -71
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var backing := PanelContainer.new()
	backing.add_theme_stylebox_override("panel", ThemeBuilder.panel(Color(0.11, 0.05, 0.17, 0.84), ThemeBuilder.GOLD_DIM, 14, 1, 4))
	center.add_child(backing)
	var strip := HBoxContainer.new()
	backing.add_child(strip)
	strip.add_theme_constant_override("separation", 16)
	if Game.flag("elara_recipe_book"):
		var cover := TextureRect.new()
		cover.texture = Shelter.icon(Shelter.RECIPE)
		cover.custom_minimum_size = Vector2(50,62)
		cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		strip.add_child(cover)
	strip.add_child(ThemeBuilder.label("Fish pie", 27, ThemeBuilder.GOLD, ThemeBuilder.serif, 6))
	for id in FIRST_STOCK:
		var icon := TextureRect.new()
		icon.texture = Items.icon(id)
		icon.custom_minimum_size = Vector2(51, 51)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		strip.add_child(icon)
		var title := "Honey (optional)" if id == "honey_jar" else Items.name_of(id)
		var entry := ThemeBuilder.label(title, 23, ThemeBuilder.INK, null, 6)
		strip.add_child(entry)
		ingredient_labels[id] = entry


func _gather_food(id: String, title: String) -> void:
	if id in Game.flag("pie_counter",[]):
		_set_aside(id)
		return
	var on_counter := id in ["egg", "flour"]
	var spot := Vector2(1298, SUPPER_SPOTS[id].y + 38) if on_counter else Vector2(1820, SUPPER_SPOTS[id].y + 38)
	await _approach(spot, title, 160)
	await Director.begin(false)
	player.face(Vector2.RIGHT)
	var item: Sprite2D = shelf_items[id]
	# Stage portions on the counter. Commit stock only when the pie is finished.
	var take := create_tween().set_trans(Tween.TRANS_SINE)
	take.tween_property(item, "position", player.position + Vector2(44, -90), 0.24)
	Audio.sfx("rustle", -8)
	await take.finished
	_set_aside(id)
	Game.set_flag("pie_counter",gathered.keys())
	await Director.end()


func _set_aside(id: String) -> void:
	var item: Sprite2D = shelf_items[id]
	var destination := Vector2(1437 + 86 * (gathered.size() % 2),813 + 58 * floori(gathered.size() / 2.0))
	gathered[id] = 1
	var entry: Label = ingredient_labels[id]
	entry.text = entry.text + "  1/1"
	entry.add_theme_color_override("font_color", ThemeBuilder.LEAF)
	item.hide()
	var portion := _prop(Items.icon(id), destination, 64)
	portion.modulate.a = 0
	portion.create_tween().tween_property(portion, "modulate:a", 1.0, 0.25)


func _cook_together() -> void:
	set_tint(Color(1, 0.89, 0.77), 0.3)
	if not Game.flag("first_pie_served"):
		if not Game.flag("pie_intro"):
			await Director.say([
				"elara/default: The page with the folded corner. Those are my trout pies.",
				"knate/thinking: I've cooked fish before. Never made the pastry.",
				"elara/default: I can show you. We keep supper ingredients on this desk. Could you get the flour and an egg? I'll find the trays.",
			])
			Game.set_flag("pie_intro")
		_supper_list()
		await _gather_food("flour", "Take flour for the crust   ·   1/4")
		await _gather_food("egg", "Take an egg   ·   2/4")
		await _gather_food("trout", "Collect the trout from the pantry   ·   3/4")
		await _gather_food("berries", "Take a handful of berries   ·   4/4")
		recipe_strip.hide()
	else:
		await _serve_first_pie(bool(Game.flag("first_pie_honey")))
		return
	await Director.begin(false)
	var knate: Actor = player if player_character == "knate" else buddy
	var elara: Actor = buddy if knate == player else player
	buddy.scripted = true
	buddy.velocity = Vector2.ZERO
	knate.face(elara)
	elara.face(knate)
	var sweet := bool(Game.flag("pie_glaze",false))
	if not Game.flags.has("pie_glaze"):
		await Director.say([
			"elara/default: I’ll bone the trout. Help me mash the berries once the pies are out?",
			"knate/default: Leave a few whole. They burst when you bite into the crust.",
			"elara/thinking: You know your way around a trout, then?",
			"knate/default: Grandpa and I used to fish before dawn. Whoever caught the least had to cook.",
			"elara/happy: How often did you cook?",
			"knate/default: I got very good at it.",
		])
		sweet = await Director.say(["elara/default: How do you want to finish it?", ["Sweeten the berries with honey.", "Keep the berries sharp."]]) == 0
		Game.set_flag("pie_glaze",sweet)
	if sweet:
		await Director.end()
		buddy.scripted = false
		recipe_strip.show()
		await _gather_food("honey_jar", "Take honey for the glaze")
		await Director.begin(false)
	recipe_strip.queue_free()
	var prep := preload("res://src/ui/kitchen_prep.gd").new()
	add_child(prep)
	for child in props.get_children():
		if child is Sprite2D and child.position.y >= 500:
			child.hide()
	await prep.play("fish_pie", true, sweet)
	HomeLife.use_ingredients(gathered)
	Game.set_flag("first_pie_served")
	Game.set_flag("first_pie_honey", sweet)
	refresh_house()
	_light(Vector2(1675, 389), 245)
	_set_pie_table()
	elara.face(knate)
	knate.face(elara)
	await Director.say([
		"elara/default: Look at that. A little honey left over for breakfast." if sweet else "elara/default: You were right to leave them sharp. I can taste the fish.",
		"knate/thinking: He’d get a bite sometimes and hand me the rod.",
		"knate/worried: I used to think he was tired.",
		"elara/default: Sounds like he liked cooking with you.",
	])
	buddy.scripted = false
	buddy.reset_trail()
	await Director.end()
	await _serve_first_pie(sweet)


func _plate_y(x: int) -> int:
	var choice := int(Game.flag("dinner_chair",0))
	return 1141 if choice >= 2 and x == [391,555][choice%2] else 1160


func _set_pie_table() -> void:
	if props.has_node("ServedPies"): return
	var plates := Node2D.new()
	plates.name = "ServedPies"
	props.add_child(plates)
	plates.z_index = 6
	plates.add_to_group("supper_dishes")
	for x in [391,555]:
		var serving := PieKitchen.plated_pie()
		plates.add_child(serving)
		serving.position = Vector2(x,_plate_y(x))


func _serve_first_pie(sweet: bool) -> void:
	_set_pie_table()
	await _approach(Vector2(553,1370 if int(Game.flag("dinner_chair",0)) >= 2 else 980), "Sit down for dinner", 175)
	await Director.begin(false)
	buddy.scripted = true
	await _seat_pair("fish_pie", true, true)
	await Director.say([
		"elara/happy: The honey took the edge off the berries. That’s my favourite bit." if sweet else "elara/happy: There’s one of those whole berries. You’re right about the crust.",
		"knate/default: Here. Have the corner.",
	])
	for guest in _setting.get_children():
		if guest is AnimatedSprite2D:
			guest.play("default")
	await Director.wait(0.9)
	await Director.say([
		"knate/worried: I just caught myself saving the other corner for him.",
		"elara/default: We can leave it there.",
	])
	await Director.wait(1.2)
	await Director.say([
		"knate/worried: I know whose name goes first. A captain brought me two orders that contradicted each other.",
		"knate/worried: I remember what he said. I can’t remember if I even asked him to sit down.",
		"elara/thinking: What would you ask him now?",
		"knate/default: Who else tried to speak to me?",
		"knate/worried: And then I’d keep my mouth shut long enough to hear the answer.",
	])
	Audio.sfx("book", -7)
	await Director.say([
		"elara/default: Here’s the ink. I’ll clear up.",
		"knate/default: Leave the dishes. We’ll do them together. Could you stay while I write?",
		"elara/default: Of course.",
	])
	await Director.wait(1.0)
	await Director.say([
		"elara/default: Take this with you tomorrow. Sweet Fresh Water. Gran’s recipe, in case you get hurt.",
		"knate/default: Thank you, Elara. For making room for me.",
		"elara/default: Same seat tomorrow?",
		"knate/default: I’ll be here.",
	])
	Game.add_item("water")
	Game.set_flag("first_supper", "rest")
	Game.goto_level("living_room", "stairs")


func _montage() -> void:
	await UI.narrate([
		"Day 52. Elara sets two places for supper.",
		"Knate stopped searching the sky for a way home.",
		"He learned the name of every tree in the Heartwood… and the tune Elara hummed while she cooked.",
		"For the first time since the night of the portal, he was happy.",
	], 2.0)

# Seat points and occlusion belong to the furniture, independent of the painting.
func _seat_pair(id: String, supper := false, first_pie := false) -> void:
	UI.hud_visible(false)
	var choice := clampi(int(Game.flag("dinner_chair",0)),0,3) if supper and buddy else 0
	var furniture := [$World/FarLeft,$World/FarRight,$World/NearLeft,$World/NearRight]
	var seats := [furniture[choice],furniture[1-choice%2]]
	var chairs: Array[Vector2] = []
	for seat in seats:
		chairs.append(world.to_local(seat.get_node("Cushion").global_position))
	var guests := [player]
	if buddy: guests.append(buddy)
	var moves := []
	var masks := []
	camera.pan_to(Vector2(530,1150),0.55,1.65)
	for i in guests.size():
		var guest: Actor = guests[i]
		guest.scripted = true
		masks.append(guest.collision_mask)
		guest.collision_mask = 0
		var path := PieKitchen.table_path(guest.position,int(chairs[i].x),chairs[i].y > 1200)
		path.append(chairs[i])
		moves.append([guest,path])
	await Director.walk_all(moves,360)
	# On the near side the backrest has to cover the cloak throughout the sit.
	var foreground: Polygon2D
	if choice >= 2:
		foreground = seats[0].get_node("Backrest")
		foreground.z_index = 8
	var sitting := Node2D.new()
	world.add_child(sitting)
	sitting.z_index = 3
	for i in guests.size():
		guests[i].collision_mask = masks[i]
		guests[i].sprite.hide()
		sitting.add_child(Sprite2D.new())
	if supper:
		for plate in get_tree().get_nodes_in_group("supper_dishes"):
			plate.z_as_relative = false
			plate.z_index = 7
	_cover_table(Rect2(282,1105,394,102),sitting)
	for frame in 4:
		for i in guests.size():
			var elf := (i == 0) == (player_character == "elara")
			if chairs[i].y > 1200:
				sitting.get_child(i).z_index = 2
				if frame < 2:
					var rising := sitting.get_child(i) as Sprite2D
					PieKitchen.dinner_pose(rising,2,1,chairs[i]+Vector2(0,14+frame*6),PieKitchen.Supper.WALK)
					rising.region_rect.size.y -= 55
					rising.position.y -= 15
				else:
					var settling := sitting.get_child(i) as Sprite2D
					settling.texture = preload("res://assets/levels/tree_home/supper_rear.png")
					settling.region_rect = Rect2(941,0,313,247)
					settling.scale = Vector2.ONE*0.56
					settling.position = chairs[i]+Vector2(0,-76 if frame == 2 else -69)
			else:
				PieKitchen.dinner_pose(sitting.get_child(i),3 if elf else 2,frame,chairs[i]+Vector2(0,10*frame))
		await Director.wait(0.085)
	sitting.queue_free()
	for guest in guests: guest.sprite.show()
	if supper: get_tree().call_group("supper_dishes","queue_free")
	_setting = Seats.place(self,chairs[0],chairs[1])
	if foreground:
		_setting.tree_exiting.connect(func():
			if is_instance_valid(foreground): foreground.z_index = 0
		)
	_cover_table(Rect2(282,1105,394,102))
	var portions: Array[Node2D] = []
	for x in ([391,555] if buddy else [391]):
		if id == "fish_pie":
			var serving := PieKitchen.plated_pie()
			serving.position = Vector2(x,_plate_y(x) if supper else 1160)
			_setting.add_child(serving)
			portions.append(serving)
			continue
		var dish := Sprite2D.new()
		dish.texture = PieKitchen.Supper.texture(id)
		dish.scale = Vector2.ONE*PieKitchen.Supper.width(id)/dish.texture.get_width()
		dish.position = Vector2(x,_plate_y(x) if supper else 1160)
		if Life.day()==7 and Life.active(): dish.modulate = Color(0.42,0.31,0.25)
		_setting.add_child(dish)
		portions.append(dish)
	if choice >= 2:
		var back := _setting.get_node("Knate") as AnimatedSprite2D
		back.hide()
	if first_pie:
		var closeup := PieKitchen.Cinema.new()
		add_child(closeup)
		closeup.first_bite()
	if id != "fish_pie" and not PieKitchen.Supper.PORTIONS.has(id):
		await _setting.call("eat")
		return
	var diners := []
	for guest in _setting.get_children():
		if guest is AnimatedSprite2D:
			var diner := preload("res://src/world/dinner_bites.gd").new()
			_setting.add_child(diner)
			_setting.move_child(diner,0)
			diners.append(diner)
			var slot := 1 if guest.position.x > 473 and portions.size() == 2 else 0
			diner.dine(guest,portions[slot],id,first_pie)
	for diner in diners:
		while not diner.done: await get_tree().process_frame
	if first_pie:
		for child in get_children():
			if child is PieKitchen.Cinema: child.queue_free()
	# Do not feed the skip press into the following dialogue.
	await get_tree().process_frame


func _start() -> void:
	var passage := preload("res://src/levels/home_passage.gd").new()
	add_child(passage)
	await passage.install(self)
	var stage := _first_night_stage()
	if level_id == "living_room" and int(Game.flag("bedtime_day",0)) > 0:
		await Director.begin(false)
		await _overnight(int(Game.flag("bedtime_day")))
		return
	if level_id == "living_room" and stage in ["arrival", "rest"]:
		await _downstairs(stage == "rest")
		return
	if level_id == "living_room" and stage == "cook":
		Game.set_objective(Vector2(324,765),"Head upstairs together")
	if not _story_supper(): return
	if Game.flag("first_supper", "") == "cook":
		await _cook_together()
		return
	if Life.active():
		Life.next_scene()
		return
	var last := bool(Game.flag("life_over"))
	await Director.begin(false)
	buddy.scripted = true
	buddy.velocity = Vector2.ZERO
	var cook: Actor = player if player_character == ("knate" if Life.day()==7 else "elara") else buddy
	var helper: Actor = buddy if cook == player else player
	cook.position = Vector2(1670,570)
	helper.position = Vector2(1490,604)
	cook.face(Vector2.UP)
	helper.face(cook)
	camera.snap_to_target()
	set_tint(Color(1,0.89,0.77),0.01)
	Audio.sfx("sizzle",-6)
	await Director.pan(Vector2(1580,570),0.9,1.38)
	if last:
		await Director.say(["elara/default: Hmm-hm-hmm… Knate, set the table! Mushroom stew tonight.","knate/happy: Already on it!"])
	else:
		await Director.wait(0.8)
	var meal: String = {5:"apple",7:"trout",20:"berries",50:"veg_stew"}.get(Life.day(),"veg_stew")
	await _seat_pair(meal)
	if last:
		await _montage()
		Audio.sfx("heartbeat")
		await Director.say(["knate/worried: Did you hear that? Outside, by the gate.","elara/default: Wait. I'm coming with you."])
		Game.goto_level("home","door")
	else:
		await Director.say(Life._evening_lines(Life.day()))
		Life.next_scene()


func _cover_table(rect: Rect2, layer: Node2D = null) -> void:
	var top := Sprite2D.new()
	top.texture = $Ground/Painting.texture
	top.region_enabled = true
	top.region_rect = rect
	top.centered = false
	top.position = rect.position
	(layer if layer else _setting).add_child(top)


func _rest() -> void:
	await Director.begin(false)
	UI.hud_visible(false)
	await UI.fade_out(0.25)
	_setting = Seats.place(self,Vector2(1390,1030),Vector2(1554,1020))
	_cover_table(Rect2(1280,1055,402,119))
	camera.follow = false
	camera.zoom = Vector2.ONE*1.55
	camera.global_position = Vector2(1475,1050)
	await UI.fade_in(0.3)
	while true:
		var choice := await Director.say([["Stand up","Stay a little longer"]])
		if choice != 1: break
		await Director.wait(3.0)
	await UI.fade_out(0.25)
	_setting.queue_free()
	camera.zoom = Vector2.ONE*camera_zoom
	camera.follow = true
	camera.snap_to_target()
	await UI.fade_in(0.25)
	UI.hud_visible(true)
	await Director.end()
