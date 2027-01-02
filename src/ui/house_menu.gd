extends RefCounted
## One list for the stove, the larder, shared meals and each furnishing spot.
const T := preload("res://src/ui/theme_builder.gd")
const DECOR := ["Wildflower vase", "Hearth lantern", "Storybooks", "Potted fern", "Orchard basket", "Carved fox", "Tea service", "Mantel clock"]
const COST := [6, 12, 8, 5, 9, 7, 14, 18]
var room: Level
var root: Control
var list: VBoxContainer
var summary: Label
var mode: String
var slot: String
var updates: Array[Callable] = []


func open(lvl: Level, section: String, place := "") -> void:
	if Director.busy or Game.transitioning or is_instance_valid(root):
		return
	room = lvl
	mode = section
	slot = place
	var menu := Menus.make_modal(section if place == "" else place, 1250)
	root = menu[0]
	var body: VBoxContainer = menu[1]
	summary = T.label("", 23, T.MUTED)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(summary)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 530
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	scroll.add_child(list)
	match section:
		"Kitchen pantry":
			for stocked in [true, false]:
				for id in Items.DB:
					var have: bool = Game.item_count(id) + HomeLife.stored(id) > 0 or Life.desk().has(id) or Game.flag("supper_basket",{}).has(id)
					if edible(id) and have == stocked and (have or supplied(id)):
						_stock(id)
		"Cook", "Recipe book":
			if Life.free_time(): _recipe(Life.dinner())
			for ready in [true, false]:
				for id in HomeLife.RECIPES:
					if Life.free_time() and id == Life.dinner(): continue
					if HomeLife.can_cook(id) == ready:
						_recipe(id)
		"Dining table":
			for id in Items.DB:
				if Items.info(id).kind == "food" and Game.item_count(id) + HomeLife.stored(id) > 0:
					_meal(id)
			if list.get_child_count() == 0:
				list.add_child(T.label("No meals yet. Cook upstairs or buy bread from Hazel.", 28))
		"Decorate":
			for index in DECOR.size():
				_furnish(index)
	var back := Menus.button("Back", close)
	body.add_child(back)
	UI.open_modal(root)
	root.get_tree().paused = true
	_refresh()
	for button in list.find_children("*", "Button", true, false):
		if not button.disabled:
			button.grab_focus.call_deferred()
			return
	back.grab_focus.call_deferred()


static func edible(id: String) -> bool:
	return Items.info(id).kind in ["food", "spice", "fish", "produce"] or id in ["berries", "herb", "mushroom", "honey_jar", "willow_tea"]


static func supplied(id: String) -> bool:
	for vendor in Market.MERCHANTS.values():
		if id in vendor.sells:
			return true
	return false


func close() -> void:
	root.get_tree().paused = false
	root.queue_free()
	updates.clear()
	root = null


func _refresh() -> void:
	match mode:
		"Kitchen pantry":
			var dishes := HomeLife.ready_dishes()
			summary.text = "%d coins    •    " % Game.coins + ("Ready to cook    " + ", ".join(dishes) if dishes.size() else "Store food here. Lay out supper on the kitchen desk.")
		"Cook", "Recipe book":
			summary.text = Life.supper_goal() if Life.free_time() else "%d of %d dishes ready    •    Uses pantry stock first, then both bags." % [HomeLife.ready_dishes().size(), HomeLife.RECIPES.size()]
		"Dining table":
			summary.text = "Serve a meal from your pantry or bag and restore vitality."
		"Decorate":
			summary.text = "%d coins    •    Buy once. Select again to put away, or place it in another spot." % Game.coins
	for update in updates:
		update.call()


func _changed() -> void:
	Audio.sfx("pickup", -6.0)
	room.refresh_house()
	Game.save_game()
	_refresh()


func _row(tex: Texture2D, title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	list.add_child(row)
	var icon := TextureRect.new()
	icon.texture = tex
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(82, 82)
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	text.add_child(T.label(title, 30, T.GOLD, T.serif))
	var detail := T.label("", 23, T.MUTED)
	detail.name = "Detail"
	text.add_child(detail)
	return row


func _action(row: Container, title: String, callback: Callable, width := 155) -> Button:
	var button := Menus.button(title, callback)
	button.custom_minimum_size = Vector2(width, 67)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 25)
	row.add_child(button)
	return button


func _stock(id: String) -> void:
	var row := _row(Items.icon(id), Items.name_of(id))
	var label: Label = row.get_child(1).get_node("Detail")
	var store := _action(row, "Store", func():
		if HomeLife.move_stock(id, 1): _changed())
	var take := _action(row, "Take", func():
		if HomeLife.move_stock(id, -1): _changed())
	var order := _action(row, "Buy • %d" % Items.price(id) if supplied(id) else "Local only", func():
		if supplied(id) and Game.spend_coins(Items.price(id)):
			Game.set_flag("pantry_" + id, HomeLife.stored(id) + 1)
			_changed(), 195)
	updates.append(func():
		label.text = "Bag  %d      Pantry  %d" % [Game.item_count(id), HomeLife.stored(id)]
		if Game.flag("supper_basket",{}).has(id):
			label.text += "      Dinner basket  %d" % Game.flag("supper_basket",{})[id]
		if Life.desk().has(id):
			label.text += "    Desk  %d" % Life.desk()[id]
		order.visible = not Life.free_time()
		store.disabled = Game.item_count(id) < 1
		take.disabled = HomeLife.stored(id) < 1
		order.disabled = not supplied(id) or Game.coins < Items.price(id))


func _recipe(id: String) -> void:
	var tonight := Life.free_time() and id == Life.dinner()
	var row := _row(Items.icon(id), (("Served • " if Life.plated() else "Tonight • ") if tonight else "") + Items.name_of(id))
	var label: Label = row.get_child(1).get_node("Detail")
	label.hide()
	var parts := HFlowContainer.new()
	parts.add_theme_constant_override("h_separation", 16)
	row.get_child(1).add_child(parts)
	for part in HomeLife.RECIPES[id].need:
		var names := []
		var count := 0
		var staged := 0
		for ingredient in part[0]:
			names.append(Items.name_of(ingredient))
			if tonight: staged += int(Life.desk().get(ingredient, 0))
			if tonight: count += int(Game.flag("supper_basket", {}).get(ingredient, 0))
			count += Game.item_count(ingredient) + HomeLife.stored(ingredient)
		count += staged
		var enough: bool = count >= part[1]
		var suffix := "" if enough else "   (need %d more)" % (part[1] - count)
		if staged: suffix += "   (desk %d)" % staged
		var tag := T.label("%s  %d/%d%s" % [" or ".join(names), count, part[1], suffix], 19, T.LEAF if enough else Color("#efa994"))
		parts.add_child(tag)
	var page: Dictionary = HomeLife.PAGES[id]
	var sources := PackedStringArray()
	for part in HomeLife.RECIPES[id].need:
		var item: String = part[0][0]
		if item == "fish": item = "trout"
		for vendor in Market.MERCHANTS.values():
			if item in vendor.sells:
				sources.append("%s at %s (%d)" % [Items.name_of(item), str(vendor.id).capitalize(), Items.price(item)])
				break
	var guide := T.label("Coins each   " + "   /   ".join(sources), 18, T.MUTED)
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.get_child(1).add_child(guide)
	if tonight and not Life.plated():
		var note := T.label("Elara: " + Life.supper_hint(), 18, T.LEAF)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.get_child(1).add_child(note)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 20)
	label.text = "%s   /   For two   /   %d min\n%s\n" % [page.title, page.minutes, page.measure]
	for i in page.method.size():
		label.text += "\n%d. %s" % [i + 1, page.method[i]]
	var buttons := VBoxContainer.new()
	buttons.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(buttons)
	var read := _action(buttons, "Recipe", func():
		label.visible = not label.visible)
	read.pressed.connect(func(): read.text = "Close page" if label.visible else "Recipe")
	if mode == "Recipe book": return
	var button := _action(buttons, "Cook", func():
		if HomeLife.can_cook(id):
			close()
			await room.cooked(id))
	button.disabled = not HomeLife.can_cook(id)
	if button.disabled: button.text = "Missing"


func _meal(id: String) -> void:
	var row := _row(Items.icon(id), Items.name_of(id))
	var label: Label = row.get_child(1).get_node("Detail")
	label.text = "%d available    •    +%d vitality" % [HomeLife.stored(id) + Game.item_count(id), Items.heal(id)]
	_action(row, "Serve", func():
		if HomeLife.stored(id) > 0:
			Game.set_flag("pantry_" + id, HomeLife.stored(id) - 1)
		elif Game.item_count(id) > 0:
			Game.remove_item(id)
		else:
			return
		close()
		room.refresh_house()
		Game.save_game()
		await room.serve(id))


func _furnish(index: int) -> void:
	var row := _row(Items.house_icon(index + 8), DECOR[index])
	var label: Label = row.get_child(1).get_node("Detail")
	var key := "furnishing_" + str(index)
	var button := _action(row, "", func():
		if not Game.flag(key) and not Game.spend_coins(COST[index]):
			return
		Game.set_flag(key)
		var places: Dictionary = Game.flag("home_decor", {}).duplicate()
		var previous := _placed(places, index)
		if not previous.is_empty():
			places.erase(previous)
		if previous != slot:
			places[slot] = index
		Game.set_flag("home_decor", places)
		_changed(), 230)
	updates.append(func():
		var places: Dictionary = Game.flag("home_decor", {})
		var previous := _placed(places, index)
		label.text = ("Placed on " + str(previous)) if not previous.is_empty() else ("In storage" if Game.flag(key) else "Willowmere furnishings")
		button.text = "Put away" if previous == slot else ("Place" if Game.flag(key) else "Buy • %d" % COST[index])
		button.disabled = not Game.flag(key) and Game.coins < COST[index])


static func _placed(places: Dictionary, index: int) -> String:
	# JSON saves round-trip numeric indices as floats.
	for key in places:
		if int(places[key]) == index:
			return key
	return ""