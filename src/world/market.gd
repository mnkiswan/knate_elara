class_name Market
extends RefCounted
## Willowmere Market's nine merchants. They are shopkeepers, not villagers:
## each one has a stall of their own and is never used as a face elsewhere in
## the Heartwood (farmers, gardeners, children and the Elder have their own art).
##
## The merchants are the painted Villager1–9 nodes in treefolk_village.tscn
## (the portraits on assets/characters/villagers/villagers.png). populate()
## moves each one to their stall, names the stall, and gives them their wares.

## node → identity. `stall` is where they stand (world px, snapped out of walls),
## `sign` is where the shop's name hangs.
const MERCHANTS := {
	"Villager1": {"name": "Pip the Fruiter", "shop": "Pip's Fruit Stall", "id": "pip",
		"sells": ["apple", "pear", "plum", "mango", "banana", "coconut", "berries"], "buys": ["produce"],
		"stall": Vector2(2570, 800), "sign": Vector2(2568, 290),
		"lines": ["villager: Apples, pears, plums, the odd mango when the Lakeside grove's feeling generous.",
			"villager: If it grows on a branch, Pip sells it. If it grows underground, go and see Poppy."],
		"barks": ["Apples! Red as a robin!", "Sweetest in the Heartwood!", "Pears, ripe today!"],
		"sad": ["Fruit stays fresh. Hope doesn't."]},
	"Villager2": {"name": "Seedsman Fenwick", "shop": "Fenwick's Seeds & Saplings", "id": "fenwick",
		"sells": ["rice_seed", "flower_seeds", "sapling"], "buys": ["seed"],
		"stall": Vector2(2040, 790), "sign": Vector2(1868, 300),
		"lines": ["villager: Seeds, bulbs, saplings and pots. Every flower in the River Bridge gardens started on this table.",
			"villager: Hollis and Wren buy their rice seed from me. Bramble and Basil buy everything else."],
		"barks": ["Seeds for spring!", "Plant today, eat tomorrow… well, next season.", "Saplings! Who wants a tree?"],
		"sad": ["Nobody's planting this week."]},
	"Villager3": {"name": "Spicer Tansy", "shop": "Tansy's Spice Cart", "id": "tansy",
		"sells": ["cinnamon", "ember_root", "sap_salt"], "buys": ["spice"],
		"stall": Vector2(2600, 1540), "sign": Vector2(2488, 990),
		"lines": ["villager: Peppercorn from beyond the river, sap-salt from the deep roots, ember-root that makes grown Rootwardens cry.",
			"villager: Elara buys the cinnamon bark. Always the cinnamon bark."],
		"barks": ["Spices from the far side!", "A pinch for luck!", "Cinnamon bark, fresh cut!"],
		"sad": ["Nobody's buying spice for a feast."]},
	"Villager4": {"name": "Grocer Poppy", "shop": "Poppy's Greengrocer", "id": "poppy",
		"sells": ["rice", "carrot", "cabbage", "tomato", "egg", "mushroom"], "buys": ["produce", "forage"],
		"stall": Vector2(990, 1400), "sign": Vector2(840, 870),
		"lines": ["villager: Roots, greens, beans and the fattest turnips in Willowmere. Grown by Hollis and Wren, sold by me!",
			"villager: Don't tell Pip, but vegetables are better than fruit. *wink*"],
		"barks": ["Turnips! Carrots! Beans!", "Greens for the pot!", "Straight from the Forest Farm!"],
		"sad": ["The carrots look sad too."]},
	"Villager5": {"name": "Baker Hazel", "shop": "Hazel's Bakehouse & Smokehouse", "id": "hazel",
		"sells": ["flour", "honey_bread", "acorn_bun", "honey_cake", "sausage"], "buys": ["food"],
		"stall": Vector2(1780, 3420), "sign": Vector2(1608, 2890),
		"lines": ["villager: Honey bread, acorn buns, and sausages from my smokehouse. I'm up before the birds, dear, every single day.",
			"villager: Elara used to come by for the burnt ends. Said they were the best part."],
		"barks": ["Bread! Honey bread!", "Still warm!", "Acorn buns, two a coin!"],
		"sad": ["I baked her favourite. Habit."]},
	"Villager6": {"name": "Old Fern", "shop": "Fern's Apothecary", "id": "fern",
		"sells": ["herb", "willow_tea", "moss_salve", "honey_jar"], "buys": ["remedy", "forage", "loot"],
		"stall": Vector2(660, 3420), "sign": Vector2(588, 2730),
		"lines": ["villager: Herbs for the cough, honey for the throat, moss-salve for scrapes. Nine hundred years and I've cured everything but old age.",
			"villager: If the Elder sends you, the willow tea is free."],
		"barks": ["Honey for the throat!", "Moss-salve for scrapes!", "Willow tea, good for what ails you."],
		"sad": ["I've no herb for this kind of hurt."]},
	"Villager7": {"name": "Fishmonger Gill", "shop": "Gill's Fish Market", "id": "gill",
		"sells": ["trout", "perch", "fishing_hook"], "buys": ["fish"],
		"stall": Vector2(1100, 2500), "sign": Vector2(1200, 1970),
		"lines": ["villager: River trout, lake perch, and a pike as long as your arm if you're early.",
			"villager: My brother Rook used to fish the River Bridge with me. Before he took the castle road. Never came back."],
		"barks": ["Fish! River fish!", "Caught at dawn!", "Trout, perch, pike!"],
		"sad": ["The river's gone grey."]},
	"Villager8": {"name": "Trader Yarrow", "shop": "Yarrow's Odds & Ends", "id": "yarrow",
		"sells": ["rope", "lamp_oil", "fishing_hook", "firewood"], "buys": ["all"],
		"stall": Vector2(2900, 3420), "sign": Vector2(3080, 2960),
		"lines": ["villager: Pouches, rope, lamp-oil, string, buttons… and I'll buy whatever you've dragged out of the forest.",
			"villager: If nobody else wants it, Yarrow does. That's the whole business."],
		"barks": ["Buying and selling!", "Odds and ends, ends and odds!", "Got something shiny? I'll take a look."],
		"sad": ["Nobody's trading today."]},
	"Villager9": {"name": "Weaver Wynne", "shop": "Wynne's Loom & Cloaks", "id": "wynne",
		"sells": ["ribbon", "scarf"], "buys": ["gift", "loot"],
		"stall": Vector2(3450, 1230), "sign": Vector2(3448, 490),
		"lines": ["villager: Cloaks and capes, all of moonlit vine. Warm in winter, cool in summer, and they never tear.",
			"villager: Elara's had me making something for you, sky-boy. Shh. It's a secret."],
		"barks": ["Cloaks and capes!", "Moonlit vines, finest thread!", "Mind the hem, it's still pinned!"],
		"sad": ["I'll keep her cloak until she's back."]},
}


static func info(node_name: String) -> Dictionary:
	return MERCHANTS.get(node_name, {})


static func by_id(id: String) -> Dictionary:
	for n in MERCHANTS:
		if MERCHANTS[n].id == id:
			return MERCHANTS[n]
	return {}


## Moves the painted merchants to their stalls and names each shop.
static func populate(lvl: Level, sad: bool) -> void:
	for n in MERCHANTS:
		var npc := lvl.get_node_or_null("World/" + n) as NPC
		if npc == null:
			continue
		var d: Dictionary = MERCHANTS[n]
		npc.display_name = d.name
		npc.lines = PackedStringArray(d.lines)
		npc.global_position = Heartwood.snap(lvl, d.stall)
		npc.add_to_group("merchants")
		npc.set_meta("merchant", d.id)
		npc.custom_talk = true
		npc.talked.connect(func(_n: NPC) -> void: talk(npc, n))
		Heartwood.npc_barks(npc, d.sad if sad else d.barks)
		shop_sign(lvl, d.shop, d.sign)


## A wooden plaque with the shop's name, hanging over the stall.
static func shop_sign(lvl: Level, text: String, pos: Vector2) -> Node2D:
	var holder := Node2D.new()
	holder.position = pos
	holder.z_index = 40
	lvl.world.add_child(holder)
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FX.ui_font())
	l.add_theme_font_size_override("font_size", 30)
	l.add_theme_color_override("font_color", Color("fff1d0"))
	l.add_theme_color_override("font_outline_color", Color(0.18, 0.09, 0.05))
	l.add_theme_constant_override("outline_size", 8)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.42, 0.25, 0.14, 0.92)
	sb.border_color = Color(0.2, 0.1, 0.06)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 4
	sb.content_margin_bottom = 6
	l.add_theme_stylebox_override("normal", sb)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	holder.add_child(l)
	l.reset_size()
	l.position = -l.size * 0.5
	return holder


# ---------------------------------------------------------------- trading
static func stock(m: Dictionary) -> Array:
	return m.get("sells", [])


## What this merchant will buy from Knate's and Elara's bags.
static func sellable(m: Dictionary) -> Array:
	var buys: Array = m.get("buys", [])
	var out := []
	for who in ["knate", "elara"]:
		for id in Game.bag(who):
			if Items.can_sell(id) and ("all" in buys or Items.info(id).kind in buys) and not id in out:
				out.append(id)
	return out


static func buy(m: Dictionary, id: String) -> bool:
	if not Game.spend_coins(Items.price(id)):
		UI.toast("Not enough coins.")
		return false
	Game.add_item(id)
	Life.market_food(id)
	Audio.sfx("pickup", -4.0)
	UI.toast("Bought %s. It's in %s's bag." % [Items.name_of(id), Game.holder(id).capitalize()])
	return true


static func sell(_m: Dictionary, id: String) -> bool:
	if Game.item_count(id) <= 0:
		return false
	Game.remove_item(id)
	Game.add_coins(Items.sell_price(id))
	Audio.sfx("chime", -10.0)
	UI.toast("Sold %s for %d coins." % [Items.name_of(id), Items.sell_price(id)])
	return true


## Talking to a merchant: their greeting (the full one the first time), any
## job they have going, then their stall.
static func talk(_npc: NPC, node_name: String) -> void:
	if Director.busy:
		return
	if Quests.is_active("life_errands") and node_name in Life.ERRANDS:
		return   # Market Day: Life runs Elara's errands with these three.
	var d: Dictionary = MERCHANTS[node_name]
	var who := str(d.id)
	if await Jobs.on_talk(who, str(d.name)):
		return
	UI.dialogue.name_override["villager"] = d.name
	if not Game.flag("met_" + who):
		Game.set_flag("met_" + who)
		await Director.say(preload("res://src/world/colony.gd").story(d.name, d.lines))
	else:
		var line := "villager: " + str((d.sad if Game.flag("abducted") else d.barks).pick_random())
		await Director.say(preload("res://src/world/colony.gd").story(d.name, [line]))
	UI.dialogue.name_override.erase("villager")
	await open_shop(d)


static func open_shop(d: Dictionary) -> void:
	var shop: Control = preload("res://src/ui/shop.gd").new()
	shop.merchant = d
	UI.open_modal(shop)
	shop.get_tree().paused = true
	Audio.sfx("ui_open", -4.0)
	await shop.closed
	shop.get_tree().paused = false
	shop.queue_free()
