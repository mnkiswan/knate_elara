extends Level
## Both rooms use the original paintings at 1:1 scale.
const Seats := preload("res://src/world/seated_pair.gd")
const Menu := preload("res://src/ui/house_menu.gd")
var menu := Menu.new()
var props: Node2D
var _setting: Node2D
var places := {}


func _story_supper() -> bool:
	return level_id == "kitchen" and (Game.flag("first_supper","") == "cook" or (Life.active() and Life.step()=="evening") or (Game.flag("life_over") and not Game.flag("abducted")))


func _setup() -> void:
	if _story_supper():
		refresh_house()
		return
	if level_id == "living_room":
		_point(Vector2(1035, 1640), "Go outside", func(): Game.goto_level("home", "door", 0.4), 160)
		_point(Vector2(324, 765), "Up to the kitchen", func(): Game.goto_level("kitchen", "start", 0.4), 215)
		_point(Vector2(733, 739), "Sleep" if not Life.active() else "Take a nap", sleep, 202)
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
		_point(Vector2(315, 655), "Down to the living room", func(): Game.goto_level("living_room", "stairs", 0.4), 196)
		_point(Vector2(1680, 515), "Cook", func(): menu.open(self, "Cook"), 170)
		_point(Vector2(1904, 780), "Pantry & groceries", func(): menu.open(self, "Kitchen pantry"), 170)
		_point(Vector2(1430, 1008), "Pantry & groceries", func(): menu.open(self, "Kitchen pantry"), 178)
		if Life.pending() and Life.day() == 52:
			var final := HomeLife._spot(self,Vector2(720,1200),"Join Elara for supper",Life._final_dinner)
			final.add_to_group("final_dinner")
			Game.set_objective(final.position)
		else:
			_point(Vector2(700,1205), "Serve dinner together", func(): menu.open(self,"Dining table"), 180)
		_place("Kitchen table", Vector2(365, 1145), Vector2(352, 1314), 94)
		_place("Kitchen counter", Vector2(1432, 505), Vector2(1340, 605), 110)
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
	_light(Vector2(1680, 389), 335)
	_prop(Items.house_icon(6), Vector2(1675, 367), 134)
	_prop(Items.house_icon(7), Vector2(1990, 445), 138)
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


func cooked(id: String) -> void:
	await Director.begin(false)
	player.face(Vector2.UP)
	Audio.sfx("chime", -5.0)
	var dish := _prop(Items.icon(id), Vector2(1440, 687), 101)
	dish.scale *= 0.2
	var pop := dish.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(dish, "scale", dish.scale * 5, 0.38)
	await pop.finished
	if buddy:
		await Director.say(HomeLife.RECIPES[id].lines)
	else:
		await Director.say(["narrator: The smell of " + Items.name_of(id).to_lower() + " fills the quiet kitchen."])
	dish.queue_free()
	await Director.end()
	UI.toast(Items.name_of(id) + " packed. Serve it at the kitchen table or store it in the pantry.")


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
	if Game.story_mode() and not Life.ongoing():
		UI.toast("The next day begins as the story unfolds.")
		return
	var calendar := Life.ongoing()
	if calendar and Life.pending() and not Life.active():
		UI.toast(str(Quests.quests.get("roam", {}).get("text", "Finish today’s plans first.")))
		return
	var overnight := not Life.active()
	var options := ["Sleep until morning" if overnight else "Rest before the outing"]
	var tomorrow := Jobs.day() + 1
	options.append("Stay up")
	var choice := await Director.say([options])
	if choice < 0 or choice == options.size() - 1:
		return
	await Director.begin(false)
	UI.hud_visible(false)
	await UI.fade_out(0.35)
	var old := player.position
	player.hide()
	if buddy: buddy.hide()
	# Reuse the painted blanket as a foreground layer over the sleeping character.
	var sleeper := Sprite2D.new()
	sleeper.texture = player.sprite.sprite_frames.get_frame_texture("idle_down", 0)
	sleeper.position = Vector2(729, 529)
	sleeper.scale = Vector2.ONE * 175.0 / sleeper.texture.get_height()
	sleeper.rotation = -0.09
	add_child(sleeper)
	var second: Sprite2D
	if buddy:
		sleeper.position.x -= 56
		sleeper.scale *= 0.8
		second = Sprite2D.new()
		second.texture = buddy.sprite.sprite_frames.get_frame_texture("idle_down", 0)
		second.position = Vector2(786, 529)
		second.scale = Vector2.ONE * 140.0 / second.texture.get_height()
		add_child(second)
	var quilt := Sprite2D.new()
	quilt.texture = $Ground/Painting.texture
	quilt.region_enabled = true
	quilt.region_rect = Rect2(598, 566, 260, 169)
	quilt.centered = false
	quilt.position = quilt.region_rect.position
	add_child(quilt)
	set_tint(Color(0.46, 0.50, 0.76), 0.05)
	await UI.fade_in(0.42)
	await get_tree().create_timer(1.45).timeout
	await UI.fade_out(0.5)
	sleeper.queue_free()
	if second: second.queue_free()
	quilt.queue_free()
	if overnight:
		if calendar:
			Life.advance_to(tomorrow)
		else:
			Jobs.new_day()
		if Jobs.available() and not Jobs.active("home_cook") and not Jobs.done("home_cook"):
			Jobs.take("home_cook")
	player.position = marker("morning", old)
	player.show()
	player.heal(player.max_hp)
	Game.refill_flasks()
	if buddy:
		buddy.position = player.position + Vector2(135, 90)
		buddy.show()
		if buddy.has_method("reset_trail"): buddy.reset_trail()
	camera.snap_to_target()
	set_tint(Color.WHITE, 0.55)
	if calendar and overnight:
		await Director.end()
		Game.goto_level("home", "cook" if Life.free_time() else "start", 0.05)
		return
	Game.next_spawn = "morning"
	Game.save_game()
	await UI.fade_in(0.65)
	UI.hud_visible(true)
	await Director.end()
	UI.toast("Day %d • Good morning!" % Jobs.day() if overnight else "Rested and ready for the outing.")


## The first dinner uses whatever the tour gathered (storyboard scenes 5, 6, 11).
func _dinner_lines() -> Array:
	var lines := ["River-fish, crisped over applewood. Wild cherries simmered with honey."]
	if Game.flag("maze_honey"):
		lines.append("On Knate's napkin, the beekeeper's label. Underneath, in Elara's hand, “He still can't point to the entrance.”")
	if Game.item_count("veg") > 0:
		lines.append("Bramble's first carrots, roasted sweet in the coals.")
	if Game.item_count("egg") > 0:
		lines.append("Mother Moss's eggs, whisked into a cloud.")
	if Game.item_count("mango") > 0 and Game.item_count("banana") > 0 and Game.item_count("coconut") > 0:
		lines.append("And for after: mango, banana and coconut, warm from the grove.")
	lines.append("Elara cooked the way other people sing — without thinking, with her whole heart.")
	return lines


func _first_dialogue() -> void:
	await Director.say([
		"narrator: Knate takes one bite. Then another. Then he stops, and his eyes go very wide.",
		"knate/shock: This is…",
		"elara/worried: Too salty? Too sweet? Be honest!",
		"knate/laugh: This is the best thing I have ever eaten. In two whole worlds!",
		"elara/flustered: W-well. Obviously. I'm the best cook in Willowmere.",
		"knate/happy: …Thank you, Elara. For everything today.",
		"elara/bliss: Eat up, Knate-from-nowhere. You live here now.",
		"narrator: Later, Elara presses a little corked flask into his hands. It smells of berries and wild honey.",
		"elara/default: Sweet Fresh Water. Gran's recipe. If you ever get hurt out there — one sip.",
		"elara/thinking: Gran used to say good food feeds more than the living. I never knew what she meant.",
	])
	Game.add_item("water")


func _montage() -> void:
	await UI.narrate([
		"Day 52. Elara sets two places for supper.",
		"Knate stopped searching the sky for a way home.",
		"He learned the name of every tree in the Heartwood… and the tune Elara hummed while she cooked.",
		"For the first time since the night of the portal, he was happy.",
	], 2.0)

# Both place settings are measured against the kitchen painting.
func _seat_pair(id: String) -> void:
	await UI.fade_out(0.35)
	UI.hud_visible(false)
	_setting = Seats.place(self,Vector2(390,1080),Vector2(555,1080))
	_cover_table(Rect2(282,1098,394,114))
	for x in ([391,555] if buddy else [391]):
		var dish := Sprite2D.new()
		dish.texture = Items.icon(id)
		dish.scale = Vector2.ONE*85/dish.texture.get_width()
		dish.position = Vector2(x,1160)
		if Life.day()==7 and Life.active(): dish.modulate = Color(0.42,0.31,0.25)
		_setting.add_child(dish)
	camera.follow = false
	camera.zoom = Vector2.ONE*1.65
	camera.global_position = Vector2(570,1095)
	await UI.fade_in(0.4)
	await _setting.call("eat")


func _start() -> void:
	if not _story_supper(): return
	var first: bool = Game.flag("first_supper","") == "cook"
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
	if first:
		await Director.say(["elara/happy: You can wash the cherries. I'll take care of the fish.","knate/grin: Even a prince can manage that."])
		await UI.narrate(_dinner_lines(),1.8)
	elif last:
		await Director.say(["elara/default: Hmm-hm-hmm… Knate, set the table! Mushroom stew tonight.","knate/happy: Already on it!"])
	else:
		await Director.wait(0.8)
	var meal: String = {5:"apple",7:"trout",20:"berries",50:"veg_stew"}.get(Life.day(),"fish_pie" if first else "veg_stew")
	await _seat_pair(meal)
	if first:
		await _first_dialogue()
		Game.set_flag("first_supper","bedtime")
		Game.goto_level("home","door")
	elif last:
		await _montage()
		Audio.sfx("heartbeat")
		await Director.say(["knate/worried: Did you hear that? Outside, by the gate.","elara/default: Wait. I'm coming with you."])
		Game.goto_level("home","door")
	else:
		await Director.say(Life._evening_lines(Life.day()))
		Life.next_scene()


func _cover_table(rect: Rect2) -> void:
	var top := Sprite2D.new()
	top.texture = $Ground/Painting.texture
	top.region_enabled = true
	top.region_rect = rect
	top.centered = false
	top.position = rect.position
	_setting.add_child(top)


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
