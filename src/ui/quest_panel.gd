class_name QuestPanel
extends PanelContainer
## Collapsible tracker at the top right, on the game's
## own parchment (assets/ui/map/parchment.png, cut from dialogue_box.png).
## Story objectives come first, then daily-life jobs and favours with what
## they still need (item icons and counts) and who to bring them to.

const T = preload("res://src/ui/theme_builder.gd")
const INK := Color("#5c2c30")
const INK_SOFT := Color("#7d5446")
const READY := Color("#2f6b2a")
const WIDTH := 440.0
## How many jobs show at once; the rest are in the Satchel's Jobs tab.
const MAX_JOBS := 3
const MAX_JOBS_TOUCH := 2

var _content: VBoxContainer
var _close: Button
var _reopen: Button
var _list: VBoxContainer
var _day: Label
var _rows := {}   # quest id -> row, to flash the one that changed


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size.x = WIDTH
	var sb := StyleBoxTexture.new()
	sb.texture = load("res://assets/ui/map/parchment.png")
	sb.set_texture_margin_all(30)
	sb.content_margin_left = 26
	sb.content_margin_right = 24
	sb.content_margin_top = 18
	sb.content_margin_bottom = 20
	add_theme_stylebox_override("panel", sb)
	_reopen = _control_button("Quests  +", "Show quests", 21)
	_reopen.hide()
	add_child(_reopen)
	var v := VBoxContainer.new()
	_content = v
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var title := T.label("Quests", 28, INK, T.serif)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(title)
	_day = T.label("", 18, INK_SOFT, T.sans_bold)
	_day.size_flags_vertical = SIZE_SHRINK_CENTER
	head.add_child(_day)
	_close = _control_button("\u00d7", "Hide quests", 28)
	head.add_child(_close)
	var rule := ColorRect.new()
	rule.color = Color(INK, 0.35)
	rule.custom_minimum_size = Vector2(0, 2)
	v.add_child(rule)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	v.add_child(_list)
	Quests.quest_updated.connect(_on_updated)
	Game.inventory_changed.connect(func(_i: String, _n: int) -> void: refresh())
	Game.flag_changed.connect(func(f: String, _v: Variant) -> void:
		if f == "hw_day" or f.begins_with("job_done_") or f == "tour_market" or f == "abducted":
			refresh())
	refresh()


func _control_button(caption: String, tip: String, font_size: int) -> Button:
	var button := Button.new()
	button.text = caption
	button.tooltip_text = tip
	button.focus_mode = FOCUS_NONE
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(44,44)
	button.add_theme_font_override("font", T.sans_bold)
	button.add_theme_font_size_override("font_size", font_size)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(12)
		style.bg_color = Color(INK, 0.0 if state == "normal" else 0.18)
		button.add_theme_stylebox_override(state, style)
		button.add_theme_color_override("font_" + state + "_color", INK)
	button.add_theme_color_override("font_color", INK)
	button.pressed.connect(_toggle)
	return button


func _toggle() -> void:
	var closing := _content.visible
	_content.visible = not closing
	_reopen.visible = closing
	custom_minimum_size.x = 0 if closing else WIDTH
	reset_size.call_deferred()


func handle_touch(point: Vector2) -> bool:
	var button := _close if _content.visible else _reopen
	if not button.is_visible_in_tree() or not button.get_global_rect().has_point(point):
		return false
	_toggle()
	return true


func _on_updated(id: String) -> void:
	refresh()
	if _rows.has(id):
		var row: Control = _rows[id]
		row.modulate = Color(1.6, 1.4, 1.0)
		row.create_tween().tween_property(row, "modulate", Color.WHITE, 0.8)


func refresh() -> void:
	if _list == null:
		return
	for c in _list.get_children():
		c.queue_free()
	_rows.clear()
	var story := []
	var jobs := []
	for id in Quests.active():
		(jobs if Jobs.DB.has(id) else story).append(id)
	_day.text = "Day %d" % Jobs.day() if Jobs.available() else ""
	var touch: bool = UI.touch_mode()
	for i in story.size():
		# The newest story objective is the one being followed: show it in full.
		_add_story(story[i], i == story.size() - 1 or not touch)
	var cap := MAX_JOBS_TOUCH if touch else MAX_JOBS
	for i in mini(jobs.size(), cap):
		_add_job(jobs[i])
	if jobs.size() > cap:
		_list.add_child(_note("+%d more in your Bag (%s)" % [jobs.size() - cap, UI.key_label("satchel")]))
	if story.is_empty() and jobs.is_empty():
		var hint := "Nothing to do right now."
		if Jobs.available():
			hint += " The notice board in Willowmere Market has work."
		_list.add_child(_note(hint))


func _add_story(id: String, full: bool) -> void:
	var q: Dictionary = Quests.quests[id]
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	var title := _title_row("◆", str(q.title), "Story", T.GOLD_DIM)
	row.add_child(title)
	var txt := str(q.text)
	if int(q.target) > 0:
		txt += "   %d / %d" % [int(q.progress), int(q.target)]
	if full:
		row.add_child(_body(txt))
	_list.add_child(row)
	_rows[id] = row


func _add_job(id: String) -> void:
	var j: Dictionary = Jobs.DB[id]
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.add_child(_title_row("●", str(j.title), str(j.tag), INK_SOFT))
	var ready := Jobs.is_ready(id)
	var need: Dictionary = j.get("need", {})
	if not need.is_empty() and not ready:
		var items := HBoxContainer.new()
		items.add_theme_constant_override("separation", 12)
		for item in need:
			var cell := HBoxContainer.new()
			cell.add_theme_constant_override("separation", 3)
			var icon := TextureRect.new()
			icon.texture = Items.icon(item)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.custom_minimum_size = Vector2(30, 30)
			cell.add_child(icon)
			var have := mini(Game.item_count(item), int(need[item]))
			cell.add_child(T.label("%d/%d" % [have, int(need[item])], 19, READY if have >= int(need[item]) else INK, T.sans_bold))
			items.add_child(cell)
		var who := _who(j)
		if who != "":
			items.add_child(T.label("for " + who, 18, INK_SOFT))
		row.add_child(items)
	elif ready:
		var who := _who(j)
		row.add_child(T.label("✓ Ready" + (" — bring it to " + who if who != "" else ""), 19, READY, T.sans_bold))
	else:
		row.add_child(_body(str(Quests.quests[id].text) if Quests.quests.has(id) else str(j.text), 2))
	_list.add_child(row)
	_rows[id] = row


func _title_row(mark: String, title: String, tag: String, mark_color: Color) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.add_child(T.label(mark, 16, mark_color, T.sans_bold))
	var t := T.label(title, 22, INK, T.serif)
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.clip_text = true
	h.add_child(t)
	var tag_l := T.label(tag.to_upper(), 13, INK_SOFT, T.sans_bold)
	tag_l.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(tag_l)
	return h


func _body(text: String, max_lines := 0) -> Label:
	var l := T.label(text, 18, INK)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(WIDTH - 70, 0)
	if max_lines > 0:
		l.max_lines_visible = max_lines
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


func _note(text: String) -> Label:
	var l := _body(text)
	l.add_theme_color_override("font_color", INK_SOFT)
	l.add_theme_font_override("font", T.serif_italic)
	return l


## "Baker Hazel", "Farmer Wren"… whoever the job is handed to.
static func _who(j: Dictionary) -> String:
	var to := str(j.get("to", ""))
	if to == "":
		return ""
	var m: Dictionary = Market.by_id(to)
	if m.has("name"):
		return str(m.name)
	return {"wren": "Farmer Wren", "hollis": "Farmer Hollis", "basil": "Gardener Basil", "bramble": "Gardener Bramble",
		"thorn": "Thorn", "willowbark": "Elder Willowbark"}.get(to, to.capitalize())
