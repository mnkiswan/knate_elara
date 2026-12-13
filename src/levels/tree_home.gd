extends Level
## Both rooms use the original paintings at 1:1 scale.
const Menu := preload("res://src/ui/house_menu.gd")
var menu := Menu.new()
var props: Node2D
var dining: Vector2
var places := {}


func _setup() -> void:
	if level_id == "living_room":
		dining = Vector2(1480, 1118)
		_point(Vector2(1035, 1640), "Go outside", func(): Game.goto_level("home", "door", 0.4), 160)
		_point(Vector2(324, 765), "Up to the kitchen", func(): Game.goto_level("kitchen", "start", 0.4), 215)
		_point(Vector2(733, 739), "Sleep" if not Life.active() else "Take a nap", sleep, 202)
		_point(Vector2(1280, 1135), "Dining table", func(): menu.open(self, "Dining table"), 172)
		_place("Wall shelf", Vector2(1138, 248), Vector2(1150, 488), 96)
		_place("Bedside stool", Vector2(938, 478), Vector2(958, 571), 78)
		_place("Dining table", Vector2(1590, 1104), Vector2(1650, 1150), 105)
		_place("Window seat", Vector2(153, 1035), Vector2(223, 1110), 112)
		if buddy:
			_point(Vector2(1430, 1290), "Give a gift", HomeLife.gift_menu, 138)
	else:
		dining = Vector2(482, 1160)
		_point(Vector2(315, 655), "Down to the living room", func(): Game.goto_level("living_room", "stairs", 0.4), 196)
		_point(Vector2(1680, 515), "Cook", func(): menu.open(self, "Cook"), 170)
		_point(Vector2(1904, 780), "Pantry & groceries", func(): menu.open(self, "Kitchen pantry"), 170)
		_point(Vector2(1430, 1008), "Pantry & groceries", func(): menu.open(self, "Kitchen pantry"), 178)
		_point(Vector2(670, 1205), "Dining table", func(): menu.open(self, "Dining table"), 180)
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
	UI.toast(Items.name_of(id) + " packed. Serve it at the table or store it in the pantry.")


func serve(id: String) -> void:
	await Director.begin(false)
	var dish := _prop(Items.icon(id), dining, 114)
	player.face(dining - player.position)
	player.heal(Items.heal(id))
	if buddy:
		buddy.heal(Items.heal(id))
		Game.set_flag("closeness", int(Game.flag("closeness", 0)) + 1)
		Game.save_game()
	Audio.sfx("chime", -6.0)
	await Director.say(["narrator: " + Items.name_of(id) + (" for two. They linger over the last bite." if buddy else " for one. The spare chair stays by the fire.")])
	dish.queue_free()
	await Director.end()


func sleep() -> void:
	var overnight := not Life.active()
	var choice := await Director.say([["Sleep until morning" if overnight else "Rest before the outing", "Stay up"]])
	if choice != 0:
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
	quilt.queue_free()
	if overnight:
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
	Game.next_spawn = "morning"
	Game.save_game()
	await UI.fade_in(0.65)
	UI.hud_visible(true)
	await Director.end()
	UI.toast("Day %d • Good morning!" % Jobs.day() if overnight else "Rested and ready for the outing.")
