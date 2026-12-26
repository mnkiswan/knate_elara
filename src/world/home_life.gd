class_name HomeLife
extends RefCounted
## Living together at Elara's glade: cook a meal from what's in your bags,
## give each other gifts, and slowly make the glade a home (a sapling from
## the Elder, flowers in the window boxes, oil for the lantern).
## Open on free days and outing mornings (Life.free_home / Life.home call open()).

const RECIPES := {
	"porridge": {"need": [[["rice"], 1], [["cinnamon"], 1]],
		"lines": ["elara/bliss: Smell that? Mum always let me draw the spiral on top."]},
	"pilaf": {"need": [[["rice"], 1], [["mushroom"], 1], [["carrot", "veg"], 1]],
		"lines": ["knate/grin: Listen. The rice is crackling!", "elara/laugh: Good. The crispy bits are mine."]},
	"berry_tart": {"need": [[["flour"], 1], [["berries", "plum"], 2]],
		"lines": ["knate/happy: I made the lattice look like our garden fence.", "elara/happy: Even the crooked part!"]},
	"curry": {"need": [[["rice"], 1], [["fish", "trout", "perch"], 1], [["ember_root"], 1]],
		"lines": ["knate/shock: Water. Please.", "elara/laugh: I did say half a root!"]},
	"veg_stew": {"need": [[["carrot"], 1], [["cabbage", "tomato"], 1], [["sap_salt"], 1]],
		"lines": ["elara/bliss: Carrots, cabbage, a pinch of sap-salt… and you stirred! It's perfect.",
			"knate/grin: I stirred SO well."]},
	"fish_pie": {"need": [[["fish", "trout", "perch"], 1], [["egg"], 1]],
		"lines": ["elara/happy: Fish pie! You fold the crust, I'll do the… everything else.",
			"knate/worried: Is it meant to be lumpy?", "elara/laugh: It's rustic."]},
	"fruit_salad": {"need": [[["apple", "pear", "plum"], 1], [["mango", "banana", "coconut"], 2]],
		"lines": ["elara/excited: Everything from the grove in one bowl!", "knate/grin: I'm keeping the coconut bit."]},
	"honey_pancakes": {"need": [[["egg"], 1], [["honey_jar"], 1]],
		"lines": ["knate/happy: Stand back. This is the one thing I can cook.",
			"narrator: The first pancake is a disaster. The second is a pancake. The third is, Elara admits, very good."]},
}
## Gifts, and what the one who gets them says.
const GIFTS := {
	"ribbon": ["elara/flustered: For… me? It's sunset orange. That's my colour.", "elara/bliss: I'm wearing it tomorrow. And the day after."],
	"scarf": ["elara/flustered: I asked Wynne to make it purple. Because… you know. You're purple.", "knate/happy: It's the warmest thing I've ever owned.", "elara/bliss: Good."],
	"honey_cake": ["elara/laugh: You bought me my own honey cake? That's like giving the baker bread!", "elara/bliss: …I love it."],
	"flower_seeds": ["elara/happy: For the window boxes? Knate, you're turning into a Tree-Folk."],
	"feather": ["elara/excited: Blue and gold! I'll put it in my hair. Don't laugh."],
}
const UPGRADES := {
	"sapling": {"flag": "home_tree", "prompt": "Plant the sapling", "offset": Vector2(-320, -120),
		"lines": ["elara/bliss: Every Tree-Folk home grows one. It'll be taller than both of us one day."]},
	"flower_seeds": {"flag": "home_flowers", "prompt": "Sow the window boxes", "offset": Vector2(260, 90),
		"lines": ["elara/happy: In a few weeks the whole door will be flowers."]},
	"lamp_oil": {"flag": "home_lantern", "prompt": "Fill the lantern", "offset": Vector2(-150, 40),
		"lines": ["knate/default: There. Now nobody comes home in the dark."]},
}


static func open(lvl: Level) -> void:
	if not Jobs.available():
		return
	if not Jobs.active("home_cook") and not Jobs.done("home_cook"):
		Jobs.take("home_cook")
	if not Jobs.active("home_plant") and not Jobs.done("home_plant"):
		Jobs.take("home_plant")
	_spot(lvl, lvl.marker("door") + Vector2(-280, 140), "Give a gift", func() -> void: gift_menu())
	for item in UPGRADES:
		var u: Dictionary = UPGRADES[item]
		if Game.flag(u.flag):
			continue
		var it := _spot(lvl, lvl.marker("door") + u.offset, u.prompt, func() -> void: pass)
		it.interacted.connect(func(_b: Node) -> void: _upgrade(lvl, item, it))


## The glade's lasting changes (shown on every visit).
static func decorate(lvl: Level) -> void:
	for item in UPGRADES:
		if Game.flag(UPGRADES[item].flag):
			_decor_one(lvl, item)


static func _decor_one(lvl: Level, item: String) -> void:
	var door := lvl.marker("door", Vector2.ZERO)
	if door == Vector2.ZERO:
		return
	var at: Vector2 = door + UPGRADES[item].offset
	match item:
		"sapling":
			Heartwood.decor(lvl, "bush_big", Heartwood.snap(lvl, at, 30), 0.8, true)
		"flower_seeds":
			for k in 4:
				Heartwood.decor(lvl, ["flower_pink", "flower_yellow", "flower_blue", "lavender"][k], Heartwood.snap(lvl, at + Vector2(k * 40 - 60, (k % 2) * 20), 16), 0.9, true)
		"lamp_oil":
			Heartwood.candle(lvl, Heartwood.snap(lvl, at, 16))


static func _spot(lvl: Level, pos: Vector2, prompt: String, cb: Callable) -> Interactable:
	var it := Interactable.new()
	it.prompt = prompt
	it.prompt_height = 110.0
	it.radius = 150.0
	it.position = Heartwood.snap(lvl, pos, 24.0)
	lvl.world.add_child(it)
	it.interacted.connect(func(_b: Node) -> void: cb.call())
	return it


static func _upgrade(lvl: Level, item: String, it: Interactable) -> void:
	var u: Dictionary = UPGRADES[item]
	if Game.item_count(item) <= 0:
		UI.toast("You need %s (from the market)." % Items.name_of(item).to_lower())
		return
	Game.remove_item(item)
	Game.set_flag(u.flag)
	it.set_enabled(false)
	Audio.sfx("chime", -6.0)
	await Director.say(u.lines)
	_decor_one(lvl, item)
	if UPGRADES.values().all(func(x: Dictionary) -> bool: return Game.flag(x.flag)):
		Jobs.mark("home_made")


# ---------------------------------------------------------------- cooking
static func stored(item: String) -> int:
	return int(Game.flag("pantry_" + item, 0))


static func move_stock(item: String, amount: int) -> bool:
	# Positive quantities move into the cupboard. Negative quantities return to the bag.
	if amount == 0 or amount > Game.item_count(item) or stored(item) + amount < 0:
		return false
	if amount > 0:
		Game.remove_item(item, amount)
	else:
		Game.add_item(item, -amount)
	Game.set_flag("pantry_" + item, stored(item) + amount)
	return true


static func can_cook(id: String) -> bool:
	if not RECIPES.has(id):
		return false
	for part in RECIPES[id].need:
		var have := 0
		for item in part[0]:
			have += Game.item_count(item) + stored(item)
		if have < int(part[1]):
			return false
	return true


static func cook(id: String) -> bool:
	if not can_cook(id):
		return false
	for part in RECIPES[id].need:
		var left := int(part[1])
		for item in part[0]:
			var used := mini(left, stored(item))
			if used:
				Game.set_flag("pantry_" + item, stored(item) - used)
				left -= used
		for item in part[0]:
			var take := mini(left, Game.item_count(item))
			if take > 0:
				Game.remove_item(item, take)
				left -= take
	Game.add_item(id)
	Jobs.mark("cooked_today")
	return true


static func _recipe_text(id: String) -> String:
	var parts := []
	for part in RECIPES[id].need:
		var names := []
		for item in part[0]:
			names.append(Items.name_of(item).to_lower())
		parts.append("%d× %s" % [int(part[1]), " or ".join(names)])
	return ", ".join(parts)


# ------------------------------------------------------------------ gifts
static func gift_menu() -> void:
	if Director.busy:
		return
	var have := GIFTS.keys().filter(func(g: String) -> bool: return Game.item_count(g) > 0)
	if have.is_empty():
		UI.toast("Nothing to give yet. Wynne's loom and Hazel's bakehouse have ideas.")
		return
	var m := Menus.make_modal("Give a Gift", 900)
	var root: Control = m[0]
	var v: VBoxContainer = m[1]
	var first: Button = null
	for g in have:
		var from := Game.holder(g)
		var to := "Elara" if from == "knate" else "Knate"
		var b := Menus.button("%s → %s" % [Items.name_of(g), to], func() -> void:
			root.queue_free()
			root.get_tree().paused = false
			give_gift(g))
		b.icon = Items.icon(g)
		b.add_theme_constant_override("icon_max_width", 56)
		v.add_child(b)
		if first == null:
			first = b
	var back := Menus.button("Back", func() -> void:
		root.queue_free()
		root.get_tree().paused = false)
	v.add_child(back)
	UI.open_modal(root)
	root.get_tree().paused = true
	first.grab_focus.call_deferred()


static func give_gift(g: String) -> void:
	Game.remove_item(g)
	Game.set_flag("closeness", int(Game.flag("closeness", 0)) + 1)
	Game.set_flag("gift_" + g)
	Audio.sfx("chime", -6.0)
	await Director.say(GIFTS[g])
