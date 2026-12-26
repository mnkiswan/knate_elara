extends Control
## The Satchel (I / LB / the HUD's Bag button): Knate's bag and Elara's bag
## side by side, the shared purse, and the jobs they've taken on.
## Pick an item to read about it, eat or drink it, or hand it to the other.

const T = preload("res://src/ui/theme_builder.gd")

signal closed

var _tab := "bags"
var _body: VBoxContainer
var _detail: VBoxContainer
var _coins: Label
var _selected := ""
var _tabs := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	theme = T.get_theme()
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.0, 0.05, 0.74)
	add_child(dim)
	var pc := PanelContainer.new()
	var sb := T.panel(Color(0.08, 0.03, 0.12, 0.97), T.GOLD_DIM, 28, 3, 40)
	sb.content_margin_left = 44
	sb.content_margin_right = 44
	sb.content_margin_top = 28
	sb.content_margin_bottom = 32
	pc.add_theme_stylebox_override("panel", sb)
	pc.set_anchors_preset(PRESET_CENTER)
	pc.custom_minimum_size = Vector2(1560, 900)
	pc.position = Vector2(-780, -450)
	add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	pc.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 20)
	v.add_child(head)
	head.add_child(T.label("Satchel", 52, T.GOLD, T.serif, 10))
	for t in [["bags", "Bags"], ["jobs", "Jobs & Favours"]]:
		var b := Button.new()
		b.text = t[1]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(220, 60)
		var id: String = t[0]
		b.pressed.connect(func() -> void: _show(id))
		head.add_child(b)
		_tabs[id] = b
	var sp := Control.new()
	sp.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(sp)
	var purse := TextureRect.new()
	purse.texture = Items.icon("purse")
	purse.custom_minimum_size = Vector2(56, 56)
	purse.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	head.add_child(purse)
	_coins = T.label("", 34, T.GOLD, T.sans_bold)
	head.add_child(_coins)
	var close := Button.new()
	close.text = "Close"
	close.set_meta("menu_back", true)
	close.custom_minimum_size = Vector2(150, 60)
	close.pressed.connect(func() -> void: closed.emit())
	head.add_child(close)
	var line := ColorRect.new()
	line.color = Color(T.GOLD_DIM.r, T.GOLD_DIM.g, T.GOLD_DIM.b, 0.6)
	line.custom_minimum_size = Vector2(0, 2)
	v.add_child(line)
	_body = VBoxContainer.new()
	_body.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(_body)
	Game.inventory_changed.connect(_on_change)
	Game.coins_changed.connect(_on_coins)
	_on_coins(Game.coins)
	_show("bags")


func _exit_tree() -> void:
	if Game.inventory_changed.is_connected(_on_change):
		Game.inventory_changed.disconnect(_on_change)
	if Game.coins_changed.is_connected(_on_coins):
		Game.coins_changed.disconnect(_on_coins)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("satchel"):
		get_viewport().set_input_as_handled()
		closed.emit()


func _on_coins(c: int) -> void:
	_coins.text = "%d coins" % c


func _on_change(_item: String, _n: int) -> void:
	if _tab == "bags":
		_show("bags")


func _show(tab: String) -> void:
	_tab = tab
	for k in _tabs:
		_tabs[k].button_pressed = k == tab
	for c in _body.get_children():
		c.queue_free()
	if tab == "bags":
		_bags()
	else:
		_jobs()


# ------------------------------------------------------------------ bags
func _bags() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	row.size_flags_vertical = SIZE_EXPAND_FILL
	_body.add_child(row)
	var first: Button = null
	for who in ["knate", "elara"]:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 10)
		row.add_child(col)
		col.add_child(T.label("Knate's bag" if who == "knate" else "Elara's bag", 32,
			Color(0.75, 0.62, 1.0) if who == "knate" else Color(1.0, 0.7, 0.45), T.serif))
		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = SIZE_EXPAND_FILL
		scroll.custom_minimum_size = Vector2(0, 430)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		col.add_child(scroll)
		var grid := GridContainer.new()
		grid.columns = 7
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		scroll.add_child(grid)
		var items := Game.bag(who)
		if items.is_empty():
			grid.add_child(T.label("Empty.", 26, T.MUTED, T.serif_italic))
		for id in items:
			var b := _slot(id)
			grid.add_child(b)
			if first == null or id == _selected:
				first = b
	_detail = VBoxContainer.new()
	_detail.custom_minimum_size = Vector2(0, 230)
	_detail.add_theme_constant_override("separation", 8)
	_body.add_child(_detail)
	if first:
		first.grab_focus.call_deferred()
		_select(_selected if Game.item_count(_selected) > 0 else str(first.get_meta("item")))
	else:
		_detail.add_child(T.label("Nothing in either bag yet. Help out around Willowmere, forage in the forest, or visit the market.", 26, T.MUTED, T.serif_italic))


func _slot(id: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(96, 96)
	b.icon = Items.icon(id)
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", 76)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	b.tooltip_text = Items.name_of(id)
	b.set_meta("item", id)
	var n := Game.item_count(id)
	if n > 1:
		var l := T.label(str(n), 24, T.INK, T.sans_bold, 6)
		l.position = Vector2(62, 62)
		b.add_child(l)
	b.focus_entered.connect(func() -> void: _select(id))
	b.pressed.connect(func() -> void: _select(id))
	return b


func _select(id: String) -> void:
	_selected = id
	if _detail == null:
		return
	for c in _detail.get_children():
		c.queue_free()
	var d := Items.info(id)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	_detail.add_child(top)
	var ic := TextureRect.new()
	ic.texture = Items.icon(id)
	ic.custom_minimum_size = Vector2(110, 110)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	top.add_child(ic)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(text)
	var n := Game.item_count(id)
	text.add_child(T.label("%s%s" % [d.name, "  ×%d" % n if n > 1 else ""], 34, T.GOLD, T.serif))
	var desc := T.label(str(d.desc), 26, T.INK, T.serif_italic)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(desc)
	var worth := "Worth %d coins at the market." % Items.sell_price(id) if Items.can_sell(id) else "Not for selling."
	text.add_child(T.label(worth, 22, T.MUTED))
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 14)
	_detail.add_child(acts)
	if Items.heal(id) > 0:
		acts.add_child(Menus.button("Eat / drink", func() -> void: use_item(id)))
	if Items.info(id).kind != "story":
		var other := "elara" if Game.holder(id) == "knate" else "knate"
		acts.add_child(Menus.button("Give to " + other.capitalize(), func() -> void:
			Game.give_item(id, other)
			UI.toast("%s is now in %s's bag." % [Items.name_of(id), other.capitalize()])))
	for b in acts.get_children():
		(b as Button).custom_minimum_size = Vector2(260, 64)


static func use_item(id: String) -> bool:
	var p = Game.player
	if p == null or Game.item_count(id) <= 0:
		return false
	if p.hp >= p.max_hp:
		UI.toast("Already full of beans.")
		return false
	p.heal(Items.heal(id))
	Game.remove_item(id)
	Audio.sfx("pickup", -4.0)
	UI.toast("%s — tasty." % Items.name_of(id))
	return true


# ------------------------------------------------------------------ jobs
func _jobs() -> void:
	_detail = null
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 680)
	_body.add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	scroll.add_child(v)
	var jobs: Array = Jobs.listing()
	if jobs.is_empty():
		v.add_child(T.label("No jobs taken. The notice board in Willowmere Market always has work, and the villagers often need a hand.", 26, T.MUTED, T.serif_italic))
	for j in jobs:
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", T.panel(T.PLUM_LIGHT, T.GOLD_DIM, 14, 2, 0))
		v.add_child(pc)
		var jv := VBoxContainer.new()
		pc.add_child(jv)
		var h := HBoxContainer.new()
		jv.add_child(h)
		h.add_child(T.label(str(j.title), 30, T.GOLD if not j.done else T.LEAF, T.serif))
		var s := Control.new()
		s.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(s)
		h.add_child(T.label("%s / %s" % [j.category, j.tag], 22, T.MUTED))
		var t := T.label(str(j.text), 24, T.INK)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		jv.add_child(t)
		if str(j.get("reward", "")) != "":
			jv.add_child(T.label("Reward: " + str(j.reward), 22, T.GOLD_DIM))
	(_tabs["jobs"] as Button).grab_focus.call_deferred()
