class_name HomeLife
extends RefCounted
## Living together at Elara's glade: cook a meal from what's in your bags,
## give each other gifts, and slowly make the glade a home (a sapling from
## the Elder, flowers in the window boxes, oil for the lantern).
## Open on free days and outing mornings (Life.free_home / Life.home call open()).

const PAGES := {
	"fish_pie": {
		"title": "Storm-night trout pockets",
		"minutes": 55,
		"measure": "220 g boneless trout or perch, 1 egg, 160 g plain flour, 90 g blackberries, 45 ml oil, 1 tsp honey if liked",
		"method": [
			"Heat oven to 200 C. Mix flour, a pinch of salt, oil and 55 ml warm water. Knead briefly, rest 10 min and roll into two thin rounds.",
			"Dice fish and season. Divide between rounds, fold and crimp. Brush with beaten egg. Bake 22-28 min until golden and the filling reaches 74 C.",
			"Simmer berries with 2 tbsp water for 5 min. Mash, sweeten if liked and spoon beside the hot pies."
		],
		"cut": "Dice the fish for two pies",
		"mix": "Crush the berries for the glaze",
		"heat": "Lift out the golden pies"
	},
	"pilaf": {
		"title": "Hollis's crispy rice pilaf",
		"minutes": 35,
		"measure": "150 g basmati rice, 200 g cultivated mushrooms, 1 large carrot, 2 tbsp oil",
		"method": [
			"Rinse and drain rice. Slice mushrooms, dice carrot. Brown mushrooms in half the oil in a wide lidded pan for 6 min. Reserve half.",
			"Add remaining oil and carrot. Soften 3 min, stir in rice for 1 min, then add 270 ml boiling water and 1/2 tsp salt.",
			"Cover on low for 13 min. Once dry, raise heat for 1 min to crisp the base. Rest covered off heat 8 min. Top with reserved mushrooms."
		],
		"cut": "Slice mushrooms and dice carrot",
		"mix": "Toast rice in the pan juices",
		"heat": "Lift as the rice starts to crackle"
	},
	"porridge": {
		"title": "Cinnamon apple rice bowls",
		"minutes": 40,
		"measure": "110 g short-grain rice, 1 tsp ground cinnamon, 2 apples, 1 tbsp butter",
		"method": [
			"Grate one apple and dice the other. Bring rice, grated apple, 650 ml water and a pinch of salt to a simmer.",
			"Cook gently for 28-32 min, stirring frequently. Add a splash of water if the grains need longer to soften.",
			"Brown diced apple in butter for 5 min. Stir in cinnamon and 2 tbsp water. Swirl the apple juices over each bowl."
		],
		"cut": "Dice one apple and grate the other",
		"mix": "Stir until the grains soften",
		"heat": "Swirl in the cinnamon apples"
	},
	"fruit_salad": {
		"title": "Orchard salad with mint honey",
		"minutes": 10,
		"measure": "1 apple, 2 small mangoes, 1 tbsp honey, 10 fresh mint leaves",
		"method": [
			"Cut the apple into matchsticks. Peel and cube the mangoes, saving any juice. Pear or plum and ripe bananas also work.",
			"Tear the mint. Mash two fruit cubes with honey, a tiny pinch of salt and 1 tbsp juice or water.",
			"Fold the dressing through the fruit just before serving. Divide between two bowls."
		],
		"cut": "Cut the orchard fruit",
		"mix": "Toss with mint and honey",
		"heat": ""
	},
	"herb_trout": {
		"title": "Dill trout with crisp skin",
		"minutes": 20,
		"measure": "2 skin-on trout fillets (150 g each), 2 tbsp chopped dill, 1/4 tsp fine salt, 1 tbsp oil, 1 tbsp butter",
		"method": [
			"Pat fillets dry and season with salt. Chop dill and mash with softened butter.",
			"Heat oil in a skillet over medium. Lay trout skin down, pressing flat for 20 seconds. Cook 4-6 min until crisp.",
			"Turn and cook another 1-3 min to 63 C at the thickest point. Melt dill butter over the flesh and serve skin up."
		],
		"cut": "Chop the dill finely",
		"mix": "Work the dill into butter",
		"heat": "Turn the crisp fillets"
	},
	"garden_omelet": {
		"title": "Folded tomato and basil omelet",
		"minutes": 15,
		"measure": "4 eggs, 1 large tomato, 8 basil leaves, 1 tbsp olive oil",
		"method": [
			"Dice tomato and tear basil. Cook tomato in half the oil over medium for 4 min until the juices thicken. Set aside.",
			"Beat eggs with a pinch of salt and 1 tbsp water. Oil the pan again. Pour in eggs over medium-low heat, drawing the edges inward.",
			"When nearly set, add tomatoes and basil to one half. Fold, cover and cook through to 71 C. Cut in two."
		],
		"cut": "Dice the tomato",
		"mix": "Whisk four eggs until streak-free",
		"heat": "Fold over tomato and basil"
	},
	"curry": {
		"title": "Ember coconut fish curry",
		"minutes": 30,
		"measure": "130 g basmati rice, 260 g boneless trout or perch, 200 ml coconut milk, 1 tsp grated ginger, 2 tsp curry powder, pinch of chili, 1 tbsp oil",
		"method": [
			"Cook rice according to the packet. Cut fish into 3 cm pieces. In a saucepan warm oil over medium-low heat.",
			"Stir ginger, curry powder and chili in oil for 30 seconds. Add coconut milk, 60 ml water and 1/4 tsp salt. Simmer 5 min.",
			"Lower fish into sauce. Poach gently for 5-8 min until fish reaches 63 C. Ladle over the rice."
		],
		"cut": "Cut the fish into chunks",
		"mix": "Stir coconut milk into the spices",
		"heat": "Lower the flame to poach the fish"
	},
	"berry_tart": {
		"title": "Bramble lattice tart",
		"minutes": 70,
		"measure": "150 g plain flour plus 1 tbsp for filling, 75 g cold butter, 240 g blackberries or diced plums, 2 tbsp honey",
		"method": [
			"Rub butter into flour with a pinch of salt. Add 2-3 tbsp cold water until dough holds. Chill 20 min. Heat oven to 190 C.",
			"Line a 16 cm tart tin with two thirds of the rolled dough. Toss fruit with honey and extra flour. Fill the shell.",
			"Cut remaining dough into strips and weave over fruit. Bake 30-35 min until bubbling and golden. Cool 10 min before slicing."
		],
		"cut": "Cut thin pastry ribbons",
		"mix": "Coat the fruit in honey and flour",
		"heat": "Lift the bubbling tart from the oven"
	},
	"apple_cakes": {
		"title": "Grandpa's apple ring cakes",
		"minutes": 25,
		"measure": "2 apples, 90 g plain flour, 1 tsp cinnamon, 1 egg, 2 tbsp oil",
		"method": [
			"Core apples and slice across into 5 mm rings. Pat dry.",
			"Whisk flour, cinnamon and a pinch of salt with egg and 100 ml water. Dip each ring in batter and let excess drip off.",
			"Heat a film of oil over medium-low. Fry in batches 2-3 min per side until golden with cooked batter and tender centers."
		],
		"cut": "Core and slice thin apple rings",
		"mix": "Dip rings in cinnamon batter",
		"heat": "Turn the golden rings"
	},
	"honey_pancakes": {
		"title": "Honey banana skillet pancakes",
		"minutes": 20,
		"measure": "1 egg, 2 tbsp honey, 100 g plain flour, 1 large ripe banana, 1 tbsp oil",
		"method": [
			"Mash half the banana until smooth. Slice the other half for topping.",
			"Beat egg with mashed fruit and 110 ml water. Fold in flour and a pinch of salt. Let stand 5 min.",
			"Oil a skillet over medium-low. Spoon six small pancakes in batches. Flip when edges set, about 2 min. Cook through another 2 min. Top with banana and honey."
		],
		"cut": "Slice half the banana",
		"mix": "Fold flour into the banana batter",
		"heat": "Flip when the edges set"
	},
	"mushroom_broth": {
		"title": "Mushroom broth with torn noodles",
		"minutes": 40,
		"measure": "300 g cultivated mushrooms, 2 tbsp parsley, 1/2 tsp fine salt, 120 g plain flour, 1 tbsp oil",
		"method": [
			"Knead flour with 60 ml water and a pinch of the salt for 4 min. Cover and rest 15 min.",
			"Meanwhile slice mushrooms. Brown in oil for 8 min. Add 750 ml water and remaining salt. Scrape up browned bits and simmer 12 min.",
			"Roll dough 1 mm thin. Tear into small strips and drop into boiling broth. Cook 4-6 min until tender throughout. Finish with parsley."
		],
		"cut": "Slice the mushrooms thinly",
		"mix": "Knead the noodle dough",
		"heat": "Tear noodles into bubbling broth"
	},
	"tomato_rice": {
		"title": "Blistered tomato egg rice",
		"minutes": 30,
		"measure": "150 g long-grain rice, 2 ripe tomatoes, 1 egg, 1 tbsp oil",
		"method": [
			"Cook rice according to the packet. Cut tomatoes into wedges. Heat oil in a wide skillet over medium-high.",
			"Sear wedges cut side down for 3 min. Season, crush half and fold in hot rice. Spread into a thin layer.",
			"Beat egg and drizzle over the rice. Stir and cook until egg is set throughout and reaches 71 C. Divide the browned edges equally."
		],
		"cut": "Wedge both tomatoes",
		"mix": "Fold rice into the tomato juices",
		"heat": "Pour a thin ribbon of egg"
	},
	"veg_stew": {
		"title": "Hearth stew with drop dumplings",
		"minutes": 40,
		"measure": "2 carrots, 250 g cabbage or chopped tomatoes, 1/2 tsp fine salt, 100 g plain flour, 2 tbsp olive oil",
		"method": [
			"Slice carrots and shred cabbage. Soften in 1 tbsp oil for 6 min. Add 700 ml water and most of the salt. Simmer 12 min.",
			"Mix flour, remaining salt, remaining oil and 75 ml water into a soft dough. Drop level teaspoons into simmering stew.",
			"Cover and simmer 12-15 min. Split the largest dumpling to check the center is cooked through. Serve with the vegetables."
		],
		"cut": "Slice carrots and chop vegetables",
		"mix": "Stir a soft dumpling dough",
		"heat": "Drop dumplings into the stew"
	}
}

const RECIPES := {
	"porridge": {"need": [[["rice"], 1], [["cinnamon"], 1], [["apple"], 2]],
		"lines": ["elara/bliss: Smell that? Mum always let me draw the spiral on top."]},
	"herb_trout": {"need": [[["trout"], 1], [["herb"], 1], [["sap_salt"], 1]], "lines": ["knate/default: The skin crisped up beautifully.", "elara/happy: Save me the crunchy end."]},
	"garden_omelet": {"need": [[["egg"], 4], [["tomato"], 1], [["herb"], 1]], "lines": ["knate/default: Hold the pan steady for me.", "elara/happy: There. Half each."]},
	"apple_cakes": {"need": [[["apple"], 2], [["flour"], 1], [["cinnamon"], 1], [["egg"], 1]], "lines": ["knate/default: Grandpa used to cut the apple thin enough to see through.", "elara/happy: Let’s do his next."]},
	"mushroom_broth": {"need": [[["mushroom"], 2], [["herb"], 1], [["sap_salt"], 1], [["flour"], 1]], "lines": ["knate/default: It smells like the clearing after rain.", "elara/happy: I was thinking the very same thing."]},
	"tomato_rice": {"need": [[["rice"], 1], [["tomato"], 2], [["egg"], 1]], "lines": ["knate/default: One egg left.", "elara/happy: Break it into the pot. We can share it."]},
	"pilaf": {"need": [[["rice"], 1], [["mushroom"], 1], [["carrot", "veg"], 1]],
		"lines": ["knate/grin: Listen. The rice is crackling!", "elara/laugh: Good. The crispy bits are mine."]},
	"berry_tart": {"need": [[["flour"], 1], [["berries", "plum"], 2], [["honey_jar"], 1]],
		"lines": ["knate/happy: I made the lattice look like our garden fence.", "elara/happy: Even the crooked part!"]},
	"curry": {"need": [[["rice"], 1], [["fish", "trout", "perch"], 1], [["ember_root"], 1], [["coconut"], 1]],
		"lines": ["knate/shock: Water. Please.", "elara/laugh: I did say half a root!"]},
	"veg_stew": {"need": [[["carrot"], 2], [["cabbage", "tomato"], 1], [["sap_salt"], 1], [["flour"], 1]],
		"lines": ["elara/bliss: Carrots, cabbage, a pinch of sap-salt… and you stirred! It's perfect.",
			"knate/grin: I stirred SO well."]},
	"fish_pie": {"need": [[["fish", "trout", "perch"], 1], [["egg"], 1], [["flour"], 1], [["berries"], 1]],
		"lines": ["elara/happy: Fish pie! You fold the crust, I'll do the… everything else.",
			"knate/worried: Is it meant to be lumpy?", "elara/laugh: It's rustic."]},
	"fruit_salad": {"need": [[["apple", "pear", "plum"], 1], [["mango", "banana"], 2], [["honey_jar"], 1], [["herb"], 1]],
		"lines": ["elara/excited: Everything from the grove in one bowl!", "knate/grin: You saved me the sweetest bit."]},
	"honey_pancakes": {"need": [[["egg"], 1], [["honey_jar"], 1], [["flour"], 1], [["banana"], 1]],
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


static func is_supper(id: String) -> bool:
	return Life.free_time() and id == Life.dinner() and not Life.plated()


# Reserve only tonight's shortfall. Free shares never become tradable items.
static func stage_supper() -> Dictionary:
	var added := {}
	if not is_supper(Life.dinner()):
		return added
	var desk := Life.desk().duplicate()
	var basket: Dictionary = Game.flag("supper_basket", {}).duplicate()
	for part in RECIPES[Life.dinner()].need:
		var left := int(part[1])
		for item in part[0]:
			left -= int(desk.get(item, 0))
		for source in ["basket", "pantry", "bag"]:
			for item in part[0]:
				if left <= 0:
					break
				var available := int(basket.get(item, 0))
				if source == "pantry":
					available = stored(item)
				elif source == "bag":
					available = Game.item_count(item)
				var take := mini(left, available)
				if take <= 0:
					continue
				match source:
					"basket":
						if take == available:
							basket.erase(item)
						else:
							basket[item] = available - take
					"pantry":
						Game.set_flag("pantry_" + item, available - take)
					"bag":
						Game.remove_item(item, take)
				desk[item] = int(desk.get(item, 0)) + take
				added[item] = take
				left -= take
	Game.set_flag("supper_basket", basket)
	Game.set_flag("supper_desk", desk)
	Life._roam_goal()
	return added


static func ingredients(id: String) -> Dictionary:
	var result := {}
	if not RECIPES.has(id):
		return result
	var reserved := is_supper(id)
	var desk := Life.desk()
	for part in RECIPES[id].need:
		var left := int(part[1])
		for item in part[0]:
			var available := int(desk.get(item, 0)) if reserved else stored(item) + Game.item_count(item)
			var take := mini(left, available)
			if take > 0:
				result[item] = take
				left -= take
		if left > 0:
			return {}
	return result


static func ready_dishes() -> PackedStringArray:
	var names := PackedStringArray()
	for id in RECIPES:
		if can_cook(id):
			names.append(Items.name_of(id))
	return names


static func can_cook(id: String) -> bool:
	return not ingredients(id).is_empty()


static func use_ingredients(parts: Dictionary) -> bool:
	if parts.is_empty():
		return false
	for item in parts:
		if stored(item) + Game.item_count(item) < parts[item]:
			return false
	for item in parts:
		var used := mini(stored(item), int(parts[item]))
		if used:
			Game.set_flag("pantry_" + item, stored(item) - used)
		if parts[item] > used:
			Game.remove_item(item, parts[item] - used)
	return true


static func cook(id: String) -> bool:
	if not can_cook(id):
		return false
	if is_supper(id):
		Game.set_flag("supper_desk", {})
		Game.set_flag("supper_basket", {})
		Game.set_flag("supper_ready", Life.day())
		Game.set_flag("farm_minutes", maxi(1080, int(Game.flag("farm_minutes", 420))))
		Life._roam_goal()
	else:
		if not use_ingredients(ingredients(id)):
			return false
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
