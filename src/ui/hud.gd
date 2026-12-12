class_name HUD
extends Control
## In-game heads-up display: portrait and vitality, Grimoire energy, quest tracker,
## world-space interaction prompt, area banner, toasts and boss health bar.

const T = preload("res://src/ui/theme_builder.gd")

var player: Node = null
var _portrait: TextureRect
var _health_display: Control
var _map_button: Button
var _necro_box: Control
var _necro_bar: ProgressBar
var _necro_label: Label
var _quest_box: VBoxContainer
var _prompt: PanelContainer
var _prompt_label: Label
var _prompt_key: Control
var _prompt_target: Node2D = null
var _toast_box: VBoxContainer
var _banner: Control
var _banner_title: Label
var _banner_sub: Label
var _boss: Control
var _boss_bar: ProgressBar
var _boss_ghost: ProgressBar
var _boss_name: Label
var _boss_actor: Node = null
var _hints: HBoxContainer
var _arrow: Control
var _arrow_t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = T.get_theme()
	_health_display = preload("res://src/ui/story_health.gd").new()
	add_child(_health_display)
	_build_status()
	_build_quests()
	_build_prompt()
	_build_toasts()
	_build_banner()
	_build_boss()
	_build_hints()
	_build_arrow()
	_build_map_button()
	Quests.quest_updated.connect(func(_id: String) -> void: _refresh_quests())
	Quests.quest_completed.connect(_on_quest_completed)
	Quests.quest_started.connect(_on_quest_started)
	Game.necro_changed.connect(_on_necro)
	Game.flag_changed.connect(func(_f: String, _v: Variant) -> void: _refresh_necro_visibility())
	Game.inventory_changed.connect(func(item: String, _n: int) -> void:
		if item == "water":
			_refresh_hints())


# ----------------------------------------------------------------- status
func _build_map_button() -> void:
	_map_button = Button.new()
	_map_button.text = "Map"
	add_child(_map_button)
	_map_button.set_anchors_preset(PRESET_CENTER_TOP)
	_map_button.offset_left = -64
	_map_button.offset_right = 64
	_map_button.offset_top = 25
	_map_button.offset_bottom = 86
	_map_button.pressed.connect(func() -> void: UI.toggle_story_map())
	_map_button.tooltip_text = "Map · M / View"
	_map_button.focus_mode = FOCUS_NONE
	var bag := Button.new()
	bag.text = "Bag"
	add_child(bag)
	bag.set_anchors_preset(PRESET_CENTER_TOP)
	bag.offset_left = 76
	bag.offset_right = 204
	bag.offset_top = 25
	bag.offset_bottom = 86
	bag.pressed.connect(func() -> void: UI.toggle_satchel())
	bag.tooltip_text = "Satchel · I / LB"
	bag.focus_mode = FOCUS_NONE
	Game.level_loaded.connect(func(_l: Node) -> void:
		bag.visible = not (Game.current_level_id.begins_with("snow_") or Game.current_level_id == "prologue"))


func story_map_button_at(point: Vector2) -> bool:
	return _map_button.is_visible_in_tree() and _map_button.get_global_rect().has_point(point)


func _build_status() -> void:
	var root := Control.new()
	root.position = Vector2(36, 28)
	add_child(root)
	var ring := Panel.new()
	ring.size = Vector2(132, 132)
	var sb := T.panel(Color(0.12, 0.06, 0.18, 0.9), T.GOLD, 66, 4, 14)
	ring.add_theme_stylebox_override("panel", sb)
	root.add_child(ring)
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.size = Vector2(112, 112)
	_portrait.position = Vector2(10, 8)
	ring.add_child(_portrait)
	_necro_box = Control.new()
	_necro_box.position = Vector2(152, 82)
	root.add_child(_necro_box)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/ui/grimoire_icon.png")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.size = Vector2(52, 52)
	icon.position = Vector2(-6, -6)
	_necro_bar = ProgressBar.new()
	_necro_bar.position = Vector2(40, 8)
	_necro_bar.size = Vector2(300, 26)
	_necro_bar.max_value = 100.0
	_necro_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.62, 0.32, 1.0)
	fill.set_corner_radius_all(10)
	fill.shadow_color = Color(0.7, 0.4, 1.0, 0.5)
	fill.shadow_size = 8
	_necro_bar.add_theme_stylebox_override("fill", fill)
	_necro_box.add_child(_necro_bar)
	_necro_box.add_child(icon)
	_necro_label = T.label("SUMMON", 18, Color(0.85, 0.75, 1.0), T.sans_bold, 6)
	_necro_label.position = Vector2(352, 6)
	_necro_box.add_child(_necro_label)
	_refresh_necro_visibility()


func bind_player(p: Node) -> void:
	player = p
	_health_display.bind(p as Player)
	_map_button.visible = p != null
	if p == null:
		return
	_portrait.texture = p.get("portrait_head")
	_refresh_necro_visibility()
	_refresh_hints()


func _refresh_necro_visibility() -> void:
	var show: bool = Game.flag("grimoire_awakened") and player != null and player.get("can_summon")
	_necro_box.visible = show
	_on_necro(Game.necro, Game.necro_max)


func _on_necro(v: float, m: float) -> void:
	_necro_bar.max_value = m
	create_tween().tween_property(_necro_bar, "value", v, 0.25)
	var ready := v >= 50.0
	_necro_label.text = ("SUMMON  " + UI.key_label("summon")) if ready else "%d%%" % int(v / m * 100.0)
	_necro_label.add_theme_color_override("font_color", T.GOLD if ready else Color(0.75, 0.65, 0.9))


# ----------------------------------------------------------------- quests
func _build_quests() -> void:
	_quest_box = VBoxContainer.new()
	_quest_box.anchor_left = 1.0
	_quest_box.anchor_right = 1.0
	_quest_box.offset_left = -560
	_quest_box.offset_right = -36
	_quest_box.offset_top = 36
	_quest_box.add_theme_constant_override("separation", 10)
	add_child(_quest_box)


func _refresh_quests() -> void:
	for c in _quest_box.get_children():
		c.queue_free()
	for id in Quests.active():
		var q: Dictionary = Quests.quests[id]
		var pc := PanelContainer.new()
		var sb := T.panel(Color(0.08, 0.03, 0.12, 0.72), Color(0.6, 0.48, 0.3, 0.7), 14, 1, 10)
		sb.content_margin_left = 20
		sb.content_margin_right = 20
		sb.content_margin_top = 10
		sb.content_margin_bottom = 12
		pc.add_theme_stylebox_override("panel", sb)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		pc.add_child(v)
		var title := T.label("•  " + q.title, 25, T.GOLD, T.serif)
		v.add_child(title)
		var txt := q.text as String
		if q.target > 0:
			txt += "   %d / %d" % [q.progress, q.target]
		var body := T.label(txt, 22, T.INK)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size = Vector2(480, 0)
		v.add_child(body)
		_quest_box.add_child(pc)


func _on_quest_started(id: String) -> void:
	Audio.sfx("quest_new", -4.0)
	toast("New objective: " + Quests.quests[id].title, T.GOLD)


func _on_quest_completed(id: String) -> void:
	Audio.sfx("quest_done", -2.0)
	toast(Quests.quests[id].title + " — complete!", T.LEAF)


# ----------------------------------------------------------------- prompt
func _build_prompt() -> void:
	_prompt = PanelContainer.new()
	var sb := T.panel(Color(0.08, 0.03, 0.12, 0.88), T.GOLD_DIM, 22, 2, 8)
	sb.content_margin_left = 12
	sb.content_margin_right = 18
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	_prompt.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	_prompt.add_child(h)
	_prompt_key = T.keycap("interact", 22)
	h.add_child(_prompt_key)
	_prompt_label = T.label("Inspect", 24, T.INK, T.sans_bold)
	h.add_child(_prompt_label)
	_prompt.visible = false
	_prompt.mouse_filter = Control.MOUSE_FILTER_STOP
	_prompt.gui_input.connect(_on_prompt_tap)
	add_child(_prompt)


## On phones the floating prompt bubble is a button: tap it to interact.
func _on_prompt_tap(event: InputEvent) -> void:
	if not UI.touch_mode():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		var down := InputEventAction.new()
		down.action = "interact"
		down.pressed = true
		Input.parse_input_event(down)
		await get_tree().process_frame
		await get_tree().process_frame
		var up := InputEventAction.new()
		up.action = "interact"
		up.pressed = false
		Input.parse_input_event(up)


func set_prompt(target: Node) -> void:
	_prompt_target = target as Node2D
	if target == null:
		_prompt.visible = false
		return
	_prompt_label.text = str(target.get("prompt"))
	(_prompt_key.get_child(0) as Label).text = UI.key_label("interact")
	_prompt_key.visible = not UI.touch_mode()
	_prompt_label.text = ("Tap: " if UI.touch_mode() else "") + _prompt_label.text
	_prompt.visible = true
	_prompt.reset_size()
	_prompt.scale = Vector2(0.7, 0.7)
	_prompt.pivot_offset = _prompt.size / 2.0
	create_tween().tween_property(_prompt, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)


func _process(_delta: float) -> void:
	_update_arrow(_delta)
	if _prompt.visible:
		if _prompt_target == null or not is_instance_valid(_prompt_target) or Director.busy:
			_prompt.visible = _prompt_target != null and is_instance_valid(_prompt_target) and not Director.busy
		if _prompt.visible:
			var h := float(_prompt_target.get("prompt_height"))
			var screen := get_viewport().get_canvas_transform() * (_prompt_target.global_position + Vector2(0, -h - 40.0))
			_prompt.position = screen - Vector2(_prompt.size.x / 2.0, _prompt.size.y)
	if _boss.visible and _boss_actor and is_instance_valid(_boss_actor):
		_boss_bar.value = _boss_actor.hp
		_boss_ghost.value = move_toward(_boss_ghost.value, _boss_bar.value, 30.0 * _delta)


# ----------------------------------------------------------------- toasts
func _build_toasts() -> void:
	_toast_box = VBoxContainer.new()
	_toast_box.anchor_left = 0.5
	_toast_box.anchor_right = 0.5
	_toast_box.anchor_top = 1.0
	_toast_box.anchor_bottom = 1.0
	_toast_box.offset_left = -600
	_toast_box.offset_right = 600
	_toast_box.offset_top = -330
	_toast_box.offset_bottom = -170
	_toast_box.alignment = BoxContainer.ALIGNMENT_END
	_toast_box.add_theme_constant_override("separation", 8)
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast_box)


func toast(text: String, color := T.INK) -> void:
	var pc := PanelContainer.new()
	var sb := T.panel(Color(0.07, 0.02, 0.1, 0.86), Color(color.r, color.g, color.b, 0.6), 24, 2, 10)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 8
	sb.content_margin_bottom = 10
	pc.add_theme_stylebox_override("panel", sb)
	pc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var l := T.label(text, 26, color, T.sans_bold)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pc.add_child(l)
	pc.modulate.a = 0.0
	_toast_box.add_child(pc)
	while _toast_box.get_child_count() > 3:
		_toast_box.get_child(0).free()
	var t := pc.create_tween()
	t.tween_property(pc, "modulate:a", 1.0, 0.2)
	t.tween_interval(2.8)
	t.tween_property(pc, "modulate:a", 0.0, 0.5)
	t.tween_callback(pc.queue_free)


# ----------------------------------------------------------------- banner
func _build_banner() -> void:
	_banner = VBoxContainer.new()
	_banner.anchor_left = 0.5
	_banner.anchor_right = 0.5
	_banner.offset_left = -700
	_banner.offset_right = 700
	_banner.offset_top = 150
	_banner.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner)
	_banner_sub = T.label("", 24, T.GOLD, T.sans_bold, 8)
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_title = T.label("", 76, T.INK, T.serif, 14)
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var line := ColorRect.new()
	line.color = T.GOLD
	line.custom_minimum_size = Vector2(520, 3)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_banner.add_child(_banner_sub)
	_banner.add_child(_banner_title)
	_banner.add_child(line)
	_banner.modulate.a = 0.0


func banner(title: String, sub := "") -> void:
	_banner_title.text = title
	_banner_sub.text = sub.to_upper()
	_banner_sub.visible = sub != ""
	var t := _banner.create_tween()
	_banner.modulate.a = 0.0
	_banner.position.y = 130
	t.tween_property(_banner, "modulate:a", 1.0, 0.8)
	t.parallel().tween_property(_banner, "position:y", 150, 0.8).set_trans(Tween.TRANS_SINE)
	t.tween_interval(2.4)
	t.tween_property(_banner, "modulate:a", 0.0, 1.0)


# ------------------------------------------------------------------- boss
func _build_boss() -> void:
	_boss = VBoxContainer.new()
	_boss.anchor_left = 0.5
	_boss.anchor_right = 0.5
	_boss.anchor_top = 1.0
	_boss.anchor_bottom = 1.0
	_boss.offset_left = -620
	_boss.offset_right = 620
	_boss.offset_top = -150
	_boss.offset_bottom = -60
	_boss.visible = false
	add_child(_boss)
	_boss_name = T.label("", 32, T.INK, T.serif, 10)
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss.add_child(_boss_name)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(1240, 30)
	_boss.add_child(holder)
	_boss_ghost = ProgressBar.new()
	_boss_ghost.show_percentage = false
	_boss_ghost.size = Vector2(1240, 30)
	var gfill := StyleBoxFlat.new()
	gfill.bg_color = Color(1.0, 0.9, 0.6, 0.8)
	gfill.set_corner_radius_all(10)
	_boss_ghost.add_theme_stylebox_override("fill", gfill)
	holder.add_child(_boss_ghost)
	_boss_bar = ProgressBar.new()
	_boss_bar.show_percentage = false
	_boss_bar.size = Vector2(1240, 30)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.85, 0.2, 0.25)
	fill.set_corner_radius_all(10)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0)
	bg.border_color = T.GOLD
	bg.set_border_width_all(3)
	bg.set_corner_radius_all(10)
	_boss_bar.add_theme_stylebox_override("fill", fill)
	_boss_bar.add_theme_stylebox_override("background", bg)
	holder.add_child(_boss_bar)


func show_boss_bar(actor: Node) -> void:
	_boss_actor = actor
	_boss_name.text = str(actor.get("display_name"))
	_boss_bar.max_value = actor.max_hp
	_boss_ghost.max_value = actor.max_hp
	_boss_bar.value = actor.hp
	_boss_ghost.value = actor.hp
	_boss.visible = true
	_boss.modulate.a = 0.0
	create_tween().tween_property(_boss, "modulate:a", 1.0, 0.6)


func hide_boss_bar() -> void:
	var t := create_tween()
	t.tween_property(_boss, "modulate:a", 0.0, 0.6)
	t.tween_callback(func() -> void: _boss.visible = false)


# -------------------------------------------------------------- objective
func _build_arrow() -> void:
	_arrow = Control.new()
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.draw.connect(func() -> void:
		var pts := PackedVector2Array([Vector2(26, 0), Vector2(-16, -18), Vector2(-8, 0), Vector2(-16, 18)])
		_arrow.draw_colored_polygon(pts, Color(0.05, 0.0, 0.08, 0.6))
		var inner := PackedVector2Array()
		for q in pts:
			inner.append(q * 0.78)
		_arrow.draw_colored_polygon(inner, T.GOLD)
		_arrow.draw_circle(Vector2.ZERO, 34.0, Color(T.GOLD.r, T.GOLD.g, T.GOLD.b, 0.0)))
	add_child(_arrow)
	_arrow.visible = false


func _update_arrow(delta: float) -> void:
	var obj = Game.objective
	if obj == null or Director.busy or Game.player == null:
		_arrow.visible = false
		return
	_arrow_t += delta
	var vp := get_viewport_rect().size
	var screen: Vector2 = get_viewport().get_canvas_transform() * (obj as Vector2)
	var margin := 90.0
	var inside := Rect2(Vector2(margin, margin), vp - Vector2(margin, margin) * 2.0).has_point(screen)
	if inside:
		# Bobbing marker above the objective
		_arrow.position = screen + Vector2(0, -150 + sin(_arrow_t * 4.0) * 10.0)
		_arrow.rotation = PI * 0.5
		_arrow.modulate.a = 0.85
		_arrow.visible = (Game.player as Node2D).global_position.distance_to(obj) > 200.0
	else:
		var c := vp / 2.0
		var d := (screen - c)
		var s := minf((vp.x / 2.0 - margin) / maxf(absf(d.x), 0.001), (vp.y / 2.0 - margin) / maxf(absf(d.y), 0.001))
		_arrow.position = c + d * s + d.normalized() * sin(_arrow_t * 5.0) * 6.0
		_arrow.rotation = d.angle()
		_arrow.modulate.a = 0.95
		_arrow.visible = true
	_arrow.queue_redraw()


# ------------------------------------------------------------------ hints
func _build_hints() -> void:
	_hints = HBoxContainer.new()
	_hints.anchor_top = 1.0
	_hints.anchor_bottom = 1.0
	_hints.offset_left = 36
	_hints.offset_top = -64
	_hints.add_theme_constant_override("separation", 18)
	_hints.modulate.a = 0.85
	add_child(_hints)


func _refresh_hints() -> void:
	for c in _hints.get_children():
		c.queue_free()
	_hints.visible = not UI.touch_mode()
	if not _hints.visible:
		return
	var attack_hint := "Throw stick" if is_instance_valid(player) and player.get("throws_sticks") else "Attack"
	var items := [["attack", attack_hint], ["dash", "Dash"], ["interact", "Interact"]]
	if player and player.get("can_summon") and Game.flag("grimoire_awakened"):
		items.append(["summon", "Summon"])
		if player.available_souls().size() > 1:
			items.append(["grimoire_next", "Soul"])
	if player and player.get("character_id") == "knate" and Game.item_count("water") > 0:
		items.append(["drink", "Sweet Fresh Water %d/%d" % [Game.item_count("water"), Game.flask_slots()]])
	items.append(["pause", "Menu"])
	for it in items:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		h.add_child(T.keycap(it[0], 18))
		h.add_child(T.label(it[1], 20, T.MUTED, T.sans_bold, 6))
		_hints.add_child(h)


func refresh_hints() -> void:
	_refresh_hints()
	_refresh_necro_visibility()
