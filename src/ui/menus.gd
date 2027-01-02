class_name Menus
extends RefCounted
## Builders for modal menus (pause, settings, controls, defeat).

const T = preload("res://src/ui/theme_builder.gd")


static func make_modal(title: String, width := 760.0) -> Array:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.theme = T.get_theme()
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.0, 0.05, 0.72)
	root.add_child(dim)
	var pc := PanelContainer.new()
	var sb := T.panel(Color(0.08, 0.03, 0.12, 0.97), T.GOLD_DIM, 28, 3, 40)
	sb.content_margin_left = 56
	sb.content_margin_right = 56
	sb.content_margin_top = 40
	sb.content_margin_bottom = 44
	pc.add_theme_stylebox_override("panel", sb)
	pc.set_anchors_preset(Control.PRESET_CENTER)
	pc.custom_minimum_size = Vector2(width, 0)
	pc.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pc.grow_vertical = Control.GROW_DIRECTION_BOTH
	root.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	pc.add_child(v)
	var tl := T.label(title, 58, T.GOLD, T.serif, 10)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tl)
	var line := ColorRect.new()
	line.color = Color(T.GOLD_DIM.r, T.GOLD_DIM.g, T.GOLD_DIM.b, 0.6)
	line.custom_minimum_size = Vector2(0, 2)
	v.add_child(line)
	root.modulate.a = 0.0
	pc.scale = Vector2(0.94, 0.94)
	root.ready.connect(func() -> void:
		pc.pivot_offset = pc.size / 2.0
		var t := root.create_tween().set_parallel()
		t.tween_property(root, "modulate:a", 1.0, 0.18)
		t.tween_property(pc, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	return [root, v]


static func button(text: String, cb: Callable, confirm_sound := true) -> Button:
	var b := Button.new()
	b.text = text
	if text in ["Back", "Cancel", "Resume"]:
		b.set_meta("menu_back", true)
	b.custom_minimum_size = Vector2(0, 96 if Settings.show_touch_controls else 74)
	b.pressed.connect(func() -> void:
		if confirm_sound:
			Audio.sfx("ui_confirm", -4.0)
		cb.call())
	b.focus_entered.connect(func() -> void: Audio.sfx("ui_move", -10.0))
	b.mouse_entered.connect(func() -> void:
		if not b.disabled and b.get_focus_mode_with_override() != Control.FOCUS_NONE:
			b.grab_focus())
	return b


static func slider_row(label_text: String, value: float, cb: Callable) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	var l := T.label(label_text, 30)
	l.custom_minimum_size = Vector2(260, 0)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(380, 44)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pct := T.label("%d%%" % int(value * 100), 26, T.MUTED)
	pct.custom_minimum_size = Vector2(80, 0)
	s.value_changed.connect(func(v: float) -> void:
		pct.text = "%d%%" % int(v * 100)
		cb.call(v)
		Audio.sfx("ui_tick", -10.0))
	h.add_child(s)
	h.add_child(pct)
	return h


static func toggle_row(label_text: String, value: bool, cb: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.text = label_text
	c.button_pressed = value
	c.toggled.connect(func(v: bool) -> void:
		Audio.sfx("ui_tick", -6.0)
		cb.call(v))
	c.focus_entered.connect(func() -> void: Audio.sfx("ui_move", -10.0))
	return c


static func settings(on_close: Callable) -> Control:
	var m := make_modal("Settings", 900)
	var root: Control = m[0]
	var v: VBoxContainer = m[1]
	v.add_child(T.label("AUDIO", 22, T.GOLD_DIM, T.sans_bold))
	v.add_child(slider_row("Master", Settings.master_volume, func(x: float) -> void: Settings.set_value("master_volume", x)))
	v.add_child(slider_row("Music", Settings.music_volume, func(x: float) -> void: Settings.set_value("music_volume", x)))
	v.add_child(slider_row("Effects", Settings.sfx_volume, func(x: float) -> void: Settings.set_value("sfx_volume", x)))
	v.add_child(T.label("DISPLAY & ACCESSIBILITY", 22, T.GOLD_DIM, T.sans_bold))
	if not OS.has_feature("web") and not OS.has_feature("mobile"):
		v.add_child(toggle_row("Fullscreen", Settings.fullscreen, func(x: bool) -> void: Settings.set_value("fullscreen", x)))
		v.add_child(toggle_row("V-Sync", Settings.vsync, func(x: bool) -> void: Settings.set_value("vsync", x)))
	v.add_child(slider_row("Screen flashes", Settings.flash_strength, func(x: float) -> void: Settings.set_value("flash_strength", x)))
	v.add_child(slider_row("Screen shake", Settings.screen_shake, func(x: float) -> void: Settings.set_value("screen_shake", x)))
	v.add_child(slider_row("Text speed", (Settings.text_speed - 0.5) / 1.5, func(x: float) -> void: Settings.set_value("text_speed", 0.5 + x * 1.5)))
	v.add_child(toggle_row("Touch controls", Settings.show_touch_controls, func(x: bool) -> void:
		Settings.set_value("show_touch_controls", x)
		UI.refresh_touch()))
	var back := button("Back", func() -> void:
		root.queue_free()
		on_close.call())
	v.add_child(back)
	root.ready.connect(func() -> void: (v.get_child(3).get_child(1) as Control).grab_focus())
	return root


static func controls(on_close: Callable) -> Control:
	var m := make_modal("Controls", 980)
	var root: Control = m[0]
	var v: VBoxContainer = m[1]
	var rows := [
		["Move", "WASD / Arrows", "Left Stick / D-Pad"],
		["Attack (combo)", "J / Left Click", "X / Square"],
		["Dash (invulnerable)", "Space / K / Right Click", "B / Circle"],
		["Interact / Talk", "E / F", "A / Cross"],
		["Summon bound soul", "Q / L", "Y / Triangle"],
		["Choose soul", "1 / 2 / 3", "RT / LT"],
		["Drink Sweet Fresh Water", "R", "RB / R1"],
		["Story map", "M", "View / Share"],
		["Advance dialogue", "E / Space / Enter / Click", "A / Cross"],
		["Skip line", "Tab", "LB / L1"],
		["Pause", "Esc / P", "Menu / Options"],
	]
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 12)
	for h in ["ACTION", "KEYBOARD & MOUSE", "GAMEPAD"]:
		grid.add_child(T.label(h, 20, T.GOLD_DIM, T.sans_bold))
	for r in rows:
		grid.add_child(T.label(r[0], 27, T.INK, T.sans_bold))
		grid.add_child(T.label(r[1], 25, T.MUTED))
		grid.add_child(T.label(r[2], 25, T.MUTED))
	v.add_child(grid)
	var back := button("Back", func() -> void:
		root.queue_free()
		on_close.call())
	v.add_child(back)
	root.ready.connect(func() -> void: back.grab_focus())
	return root
