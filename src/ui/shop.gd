extends Control
## A merchant's stall: buy their wares with the shared purse, or sell them
## what's in Knate's and Elara's bags. Opened by Market.talk().

const T = preload("res://src/ui/theme_builder.gd")

signal closed

var merchant := {}     ## an entry of Market.MERCHANTS
var _tab := "buy"
var _list: VBoxContainer
var _coins: Label
var _tabs := {}
var _note: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	theme = T.get_theme()
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.0, 0.05, 0.6)
	add_child(dim)
	var pc := PanelContainer.new()
	var sb := T.panel(Color(0.1, 0.05, 0.03, 0.97), Color(0.7, 0.5, 0.3), 26, 3, 40)
	sb.content_margin_left = 40
	sb.content_margin_right = 40
	sb.content_margin_top = 26
	sb.content_margin_bottom = 30
	pc.add_theme_stylebox_override("panel", sb)
	pc.set_anchors_preset(PRESET_CENTER)
	pc.custom_minimum_size = Vector2(1180, 860)
	pc.position = Vector2(-590, -430)
	add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	pc.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	v.add_child(head)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(titles)
	titles.add_child(T.label(str(merchant.get("shop", "Stall")), 46, T.GOLD, T.serif, 8))
	titles.add_child(T.label(str(merchant.get("name", "")), 26, T.MUTED, T.serif_italic))
	var purse := TextureRect.new()
	purse.texture = Items.icon("purse")
	purse.custom_minimum_size = Vector2(56, 56)
	purse.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	head.add_child(purse)
	_coins = T.label("", 34, T.GOLD, T.sans_bold)
	head.add_child(_coins)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 12)
	v.add_child(tabs)
	for t in [["buy", "Buy"], ["sell", "Sell"]]:
		var b := Button.new()
		b.text = t[1]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(200, 60)
		var id: String = t[0]
		b.pressed.connect(func() -> void: _show(id))
		tabs.add_child(b)
		_tabs[id] = b
	var sp := Control.new()
	sp.size_flags_horizontal = SIZE_EXPAND_FILL
	tabs.add_child(sp)
	var close := Button.new()
	close.text = "Leave"
	close.set_meta("menu_back", true)
	close.custom_minimum_size = Vector2(180, 60)
	close.pressed.connect(func() -> void: closed.emit())
	tabs.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	_note = T.label("", 24, T.MUTED, T.serif_italic)
	v.add_child(_note)
	Game.coins_changed.connect(_on_coins)
	_on_coins(Game.coins)
	_show("buy")


func _exit_tree() -> void:
	if Game.coins_changed.is_connected(_on_coins):
		Game.coins_changed.disconnect(_on_coins)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()


func _on_coins(c: int) -> void:
	_coins.text = "%d coins" % c


func _show(tab: String) -> void:
	_tab = tab
	for k in _tabs:
		_tabs[k].button_pressed = k == tab
	for c in _list.get_children():
		c.queue_free()
	var first: Button = null
	var rows: Array = Market.stock(merchant) if tab == "buy" else Market.sellable(merchant)
	for id in rows:
		var b := _row(id, tab)
		if first == null and not b.disabled:
			first = b
	if rows.is_empty():
		_list.add_child(T.label("Nothing %s wants from your bags right now." % str(merchant.get("name", "")).split(" ")[-1]
			if tab == "sell" else "Sold out!", 26, T.MUTED, T.serif_italic))
	_note.text = ("Prices are per item. The purse is shared, so Elara will see what you spend." if tab == "buy"
		else "Merchants pay half the market price. Keepsakes are never for sale.")
	if first:
		first.grab_focus.call_deferred()
	else:
		(_tabs[tab] as Button).grab_focus.call_deferred()


func _row(id: String, tab: String) -> Button:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", T.panel(Color(0.2, 0.12, 0.08, 0.9), Color(0.5, 0.36, 0.22), 14, 2, 0))
	_list.add_child(pc)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	pc.add_child(h)
	var ic := TextureRect.new()
	ic.texture = Items.icon(id)
	ic.custom_minimum_size = Vector2(72, 72)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	h.add_child(ic)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(text)
	var have := Game.item_count(id)
	text.add_child(T.label(Items.name_of(id) + ("   (you have %d)" % have if have > 0 else ""), 28, T.INK, T.sans_bold))
	var d := T.label(str(Items.info(id).desc), 22, T.MUTED, T.serif_italic)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(d)
	var price := Items.price(id) if tab == "buy" else Items.sell_price(id)
	var b := Button.new()
	b.text = ("Buy · %d" if tab == "buy" else "Sell · %d") % price
	b.custom_minimum_size = Vector2(220, 64)
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	b.disabled = tab == "buy" and Game.coins < price
	b.pressed.connect(func() -> void:
		if tab == "buy":
			Market.buy(merchant, id)
		else:
			Market.sell(merchant, id)
		var keep := id
		_show(tab)
		for row in _list.get_children():
			var btn := row.find_children("*", "Button", true, false)
			if not btn.is_empty() and str(btn[0].get_meta("item", "")) == keep and not btn[0].disabled:
				btn[0].grab_focus.call_deferred())
	b.set_meta("item", id)
	b.focus_entered.connect(func() -> void: Audio.sfx("ui_move", -12.0))
	h.add_child(b)
	return b
