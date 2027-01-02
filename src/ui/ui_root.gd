extends Node
## UI autoload: owns every overlay layer (HUD, dialogue, menus, fades,
## letterbox, chapter cards, touch controls) and input-device awareness.

const T = preload("res://src/ui/theme_builder.gd")

var hud: HUD
var dialogue: DialogueBox
var touch: TouchControls
var _fade: ColorRect
var _flash: ColorRect
var _bars_top: ColorRect
var _bars_bot: ColorRect
var _card: Control
var _modal_layer: CanvasLayer
var _pause_root: Control = null
var _story_map: Control = null
var _defeat_root: Control = null
var _vignette: ColorRect
var using_gamepad := false
var _hud_layer: CanvasLayer
var _card_active := false
var _card_skip := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	T.fonts()
	_hud_layer = _layer(10)
	hud = HUD.new()
	_hud_layer.add_child(hud)
	hud.visible = false
	var vl := _layer(5)
	_vignette = ColorRect.new()
	_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vm := ShaderMaterial.new()
	vm.shader = load("res://shaders/vignette.gdshader")
	_vignette.material = vm
	vl.add_child(_vignette)
	_vignette.visible = false
	var tl := _layer(20)
	touch = TouchControls.new()
	tl.add_child(touch)
	refresh_touch()
	var bl := _layer(70)
	_bars_top = _bar(bl, true)
	_bars_bot = _bar(bl, false)
	var dl := _layer(80)
	dialogue = DialogueBox.new()
	dl.add_child(dialogue)
	var cl := _layer(85)
	_card = Control.new()
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_card)
	_modal_layer = _layer(95)
	var fl := _layer(100)
	_flash = ColorRect.new()
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.add_child(_flash)
	_fade = ColorRect.new()
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color(0.03, 0.01, 0.05, 1.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.add_child(_fade)


func _layer(n: int) -> CanvasLayer:
	var l := CanvasLayer.new()
	l.layer = n
	add_child(l)
	return l


func _bar(parent: Node, top: bool) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0, 0, 0, 1)
	r.anchor_right = 1.0
	if top:
		r.anchor_bottom = 0.0
		r.offset_bottom = 0.0
	else:
		r.anchor_top = 1.0
		r.anchor_bottom = 1.0
		r.offset_top = 0.0
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


# ----------------------------------------------------------- device glyphs
## "xbox", "playstation" or "nintendo": decides the face-button names shown.
var pad_family := "xbox"


func _input(event: InputEvent) -> void:
	# A phone that somehow started with touch controls off: turn them on at the first touch.
	if event is InputEventScreenTouch and not Settings.show_touch_controls and (OS.has_feature("mobile") or OS.has_feature("web")) and event.pressed:
		Settings.set_value("show_touch_controls", true)
		refresh_touch()
	var pad := event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5)
	var kb := event is InputEventKey or event is InputEventMouseButton
	if pad:
		var family := _family_for(event.device)
		if not using_gamepad or family != pad_family:
			using_gamepad = true
			pad_family = family
			hud.refresh_hints()
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and not OS.has_feature("mobile"):
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		_recover_focus(event)
	elif kb and using_gamepad:
		using_gamepad = false
		hud.refresh_hints()
	if (kb or (event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() > 2.0)) \
			and Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Menus can lose focus (a mouse click on empty space, a closed sub-menu).
## The next pad press puts it back on the first button of the open menu.
func _recover_focus(event: InputEvent) -> void:
	if get_viewport().gui_get_focus_owner() != null:
		return
	if not (event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_left") \
			or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_accept")):
		return
	var root: Node = _modal_layer.get_child(-1) if _modal_layer.get_child_count() > 0 else get_tree().current_scene
	if root == null:
		return
	for c in root.find_children("*", "BaseButton", true, false):
		var b := c as BaseButton
		if b.is_visible_in_tree() and not b.disabled and b.get_focus_mode_with_override() != Control.FOCUS_NONE:
			b.grab_focus()
			get_viewport().set_input_as_handled()
			return


static func _family_for(device: int) -> String:
	var n := (Input.get_joy_name(device) + " " + str(Input.get_joy_info(device).get("vendor_id", ""))).to_lower()
	if "ps3" in n or "ps4" in n or "ps5" in n or "playstation" in n or "dualshock" in n or "dualsense" in n or "sony" in n or n.ends_with(" 1356"):
		return "playstation"
	if "nintendo" in n or "switch" in n or "joy-con" in n or n.ends_with(" 1406") or n.ends_with(" 0x057e"):
		return "nintendo"
	return "xbox"


func key_label(action: String) -> String:
	const KEY := {"attack": "J", "dash": "SPACE", "interact": "E", "summon": "Q", "pause": "ESC", "advance": "E", "skip": "TAB", "drink": "R", "grimoire_next": "1-3", "map": "M", "satchel": "I"}
	if not using_gamepad:
		return KEY.get(action, action.to_upper())
	# Godot names pad buttons by position (bottom/right/left/top), so only the label changes.
	const FACES := {
		"xbox": ["A", "B", "X", "Y", "LB", "RB", "RT", "MENU", "VIEW"],
		"playstation": ["CROSS", "CIRCLE", "SQUARE", "TRIANGLE", "L1", "R1", "R2", "OPTIONS", "SHARE"],
		"nintendo": ["B", "A", "Y", "X", "L", "R", "ZR", "+", "-"],
	}
	const SLOT := {"interact": 0, "advance": 0, "dash": 1, "attack": 2, "summon": 3, "skip": 4, "drink": 5, "grimoire_next": 6, "pause": 7, "map": 8, "satchel": 4}
	if not SLOT.has(action):
		return action.to_upper()
	return FACES[pad_family][SLOT[action]]


# ------------------------------------------------------------- fades etc.
func fade_out(time := 0.6) -> void:
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, time)
	await t.finished


func fade_in(time := 0.8) -> void:
	var t := create_tween()
	t.tween_property(_fade, "color:a", 0.0, time)
	await t.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_black(on: bool) -> void:
	_fade.color.a = 1.0 if on else 0.0


func flash(color := Color(1, 1, 1), time := 0.5) -> void:
	_flash.color = Color(color,color.a * Settings.flash_strength)
	create_tween().tween_property(_flash, "color:a", 0.0, time)


func letterbox(on: bool, time := 0.5) -> void:
	var h := 120.0 if on else 0.0
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(_bars_top, "offset_bottom", h, time)
	t.tween_property(_bars_bot, "offset_top", -h, time)
	hud.modulate.a = 0.0 if on else 1.0


func vignette(on: bool) -> void:
	_vignette.visible = on


func hud_visible(on: bool) -> void:
	hud.visible = on
	refresh_touch()


func refresh_touch() -> void:
	TouchControls.set_touch_mode(Settings.show_touch_controls)
	touch.visible = Settings.show_touch_controls and (hud.visible or touch.kitchen_mode)
	if hud:
		hud.refresh_hints()


## True when the player is on a phone/tablet using the on-screen controls.
func touch_mode() -> bool:
	return Settings.show_touch_controls


func bind_player(p: Node) -> void:
	hud.bind_player(p)


func set_prompt(target: Node) -> void:
	hud.set_prompt(target)


func toast(text: String, color := T.INK) -> void:
	if not Audio.nature_only:
		hud.toast(text, color)


func banner(title: String, sub := "") -> void:
	if not Audio.nature_only:
		hud.banner(title, sub)


func show_boss_bar(a: Node) -> void:
	hud.show_boss_bar(a)


func hide_boss_bar() -> void:
	hud.hide_boss_bar()


# ---------------------------------------------------------- chapter cards
## Full-screen chapter title (e.g. "Chapter I" / "The Girl of the Vines").
func chapter_card(kicker: String, title: String, hold := 2.6) -> void:
	for c in _card.get_children():
		c.queue_free()
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.01, 0.05, 1.0)
	_card.add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 18)
	_card.add_child(v)
	var k := T.label(kicker.to_upper(), 30, T.GOLD, T.sans_bold)
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tl := T.label(title, 96, T.INK, T.serif)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var line := ColorRect.new()
	line.color = T.GOLD_DIM
	line.custom_minimum_size = Vector2(0, 2)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(k)
	v.add_child(tl)
	v.add_child(line)
	_card.modulate.a = 0.0
	tl.modulate.a = 0.0
	Audio.sfx("chapter", -2.0)
	var t := create_tween()
	t.tween_property(_card, "modulate:a", 1.0, 0.6)
	t.tween_property(tl, "modulate:a", 1.0, 0.9)
	t.parallel().tween_property(line, "custom_minimum_size:x", 640.0, 1.2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_card_active = true
	_card_skip = false
	await _hold(1.6 + hold)
	t.kill()
	if not is_instance_valid(tl) or tl.is_queued_for_deletion():
		return
	_card_active = false
	tl.modulate.a = 1.0
	var t2 := create_tween()
	t2.tween_property(_card, "modulate:a", 0.0, 0.8)
	await t2.finished
	if is_instance_valid(v):
		v.queue_free()
	if is_instance_valid(bg):
		bg.queue_free()


## Full-screen narration over black (prologue text, montages).
func narrate(lines: Array, hold := 2.4, bg_alpha := 1.0) -> void:
	for c in _card.get_children():
		c.queue_free()
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.0, 0.04, bg_alpha)
	_card.add_child(bg)
	_card.modulate.a = 1.0
	var l := T.label("", 46, T.INK, T.serif_italic, 0)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.anchor_left = 0.15
	l.anchor_right = 0.85
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card.add_child(l)
	_card_active = true
	for line in lines:
		l.text = str(line)
		l.modulate.a = 0.0
		_card_skip = false
		var t := create_tween()
		t.tween_property(l, "modulate:a", 1.0, 0.7)
		await _hold(0.7 + hold + str(line).length() * 0.018)
		t.kill()
		var t3 := create_tween()
		t3.tween_property(l, "modulate:a", 0.0, 0.5)
		await t3.finished
	_card_active = false
	var t2 := create_tween()
	t2.tween_property(_card, "modulate:a", 0.0, 0.5)
	await t2.finished
	for c in _card.get_children():
		c.queue_free()
	_card.modulate.a = 1.0


## Waits `time` seconds unless the player presses advance/skip.
func _hold(time: float) -> void:
	var left := time
	while left > 0.0 and not _card_skip:
		await get_tree().process_frame
		left -= get_process_delta_time()
	_card_skip = false


# ------------------------------------------------------------------ pause
func _unhandled_input(event: InputEvent) -> void:
	# B / Esc backs out of the open sub-menu (Settings, Controls) or the pause menu.
	if event.is_action_pressed("ui_cancel") and menu_open() and not is_instance_valid(_story_map):
		var top := _modal_layer.get_child(-1)
		for b in top.find_children("*", "Button", true, false):
			if b.has_meta("menu_back") and b.is_visible_in_tree() and not b.disabled:
				get_viewport().set_input_as_handled()
				b.pressed.emit()
				return
	if _card_active and (event.is_action_pressed("advance") or event.is_action_pressed("skip")):
		_card_skip = true
		get_viewport().set_input_as_handled()
		return
	var map_key: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M
	var map_pad: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_BACK
	if map_key or map_pad or (is_instance_valid(_story_map) and event.is_action_pressed("pause")):
		toggle_story_map()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("satchel") and not is_instance_valid(_satchel) and not menu_open():
		toggle_satchel()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause"):
		if _defeat_root:
			return
		if _pause_root:
			close_pause()
		elif Game.level and not Game.transitioning and get_tree().current_scene and get_tree().current_scene.has_method("fx_parent"):
			open_pause()
		get_viewport().set_input_as_handled()


var _satchel: Control = null


## Knate's and Elara's bags, the purse and their jobs (I / LB / Bag button).
func toggle_satchel() -> void:
	if Audio.nature_only:
		return
	if is_instance_valid(_satchel):
		_satchel.queue_free()
		_satchel = null
		get_tree().paused = false
		Audio.sfx("ui_back", -6.0)
		return
	if Game.transitioning or Director.busy or not is_instance_valid(Game.player) or Game.player.dead or get_tree().paused:
		return
	if Game.current_level_id.begins_with("snow_") or Game.current_level_id == "prologue":
		return
	_satchel = preload("res://src/ui/satchel.gd").new()
	_satchel.closed.connect(toggle_satchel)
	_modal_layer.add_child(_satchel)
	get_tree().paused = true
	Audio.sfx("ui_open", -4.0)


func toggle_story_map() -> void:
	if Audio.nature_only:
		return
	if is_instance_valid(_story_map):
		_story_map.queue_free()
		_story_map = null
		get_tree().paused = false
		return
	if Game.transitioning or Director.busy or not is_instance_valid(Game.player) or Game.player.dead or get_tree().paused:
		return
	if Game.current_level_id == "prologue":
		return
	# The first Snow Realm (old saves) has no painted map: it keeps the route diagram.
	var legacy := Game.current_level_id in preload("res://src/levels/snow_layouts.gd").ROOMS \
		and not Game.current_level_id in preload("res://src/levels/snow_campaign_layout.gd").SITES
	_story_map = (preload("res://src/ui/route_map.gd") if legacy else preload("res://src/ui/story_map.gd")).new()
	_story_map.closed.connect(toggle_story_map)
	_modal_layer.add_child(_story_map)
	get_tree().paused = true
	Audio.sfx("ui_open", -4.0)


func open_pause() -> void:
	get_tree().paused = true
	Audio.sfx("ui_open", -4.0)
	Audio.duck_music(-8.0, 0.2)
	var m := Menus.make_modal("Paused", 640)
	_pause_root = m[0]
	var v: VBoxContainer = m[1]
	var area := T.label(Game.LEVEL_NAMES.get(Game.current_level_id, ""), 26, T.MUTED, T.serif_italic)
	area.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(area)
	var resume := Menus.button("Resume", close_pause)
	v.add_child(resume)
	v.add_child(Menus.button("Settings", func() -> void:
		_pause_root.visible = false
		_modal_layer.add_child(Menus.settings(func() -> void:
			_pause_root.visible = true
			resume.grab_focus()))))
	v.add_child(Menus.button("Controls", func() -> void:
		_pause_root.visible = false
		_modal_layer.add_child(Menus.controls(func() -> void:
			_pause_root.visible = true
			resume.grab_focus()))))
	v.add_child(Menus.button("Restart from checkpoint", func() -> void:
		close_pause()
		Game.respawn()))
	if Game._can_resume_here():
		v.add_child(Menus.button("Save Game", func() -> void:
			var saved := Game.save_game()
			close_pause()
			toast("Game saved" if saved else "Could not save progress.")))
	v.add_child(Menus.button("Quit to title", func() -> void:
		close_pause()
		Game.goto_title()))
	_modal_layer.add_child(_pause_root)
	resume.grab_focus()


func close_pause() -> void:
	if _pause_root:
		_pause_root.queue_free()
		_pause_root = null
	for c in _modal_layer.get_children():
		c.queue_free()
	get_tree().paused = false
	Audio.unduck_music(0.3)


func show_defeat() -> void:
	if _defeat_root:
		return
	get_tree().paused = true
	var m := Menus.make_modal("You have fallen", 720)
	_defeat_root = m[0]
	var v: VBoxContainer = m[1]
	var tips := [
		"Dash through attacks — you are untouchable mid-dash.",
		"Enemies flash red right before they strike.",
		"Finish a 3-hit combo for a heavy, staggering blow.",
		"Hitting foes fills the Grimoire. Summon at 50%.",
		"Hearts sometimes drop from defeated enemies.",
	]
	if is_instance_valid(Game.player) and Game.player.get("basement_melee"):
		tips = ["Dash past the shields and intercept the runners.", "Circle the stone to reach Grandpa."]
	var tip := T.label(tips[randi() % tips.size()], 26, T.MUTED, T.serif_italic)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(tip)
	var retry := Menus.button("Rise again", func() -> void:
		_close_defeat()
		Game.respawn())
	v.add_child(retry)
	v.add_child(Menus.button("Quit to title", func() -> void:
		_close_defeat()
		Game.goto_title()))
	_modal_layer.add_child(_defeat_root)
	retry.grab_focus()


func _close_defeat() -> void:
	if _defeat_root:
		_defeat_root.queue_free()
		_defeat_root = null
	get_tree().paused = false


func menu_open() -> bool:
	return _modal_layer.get_child_count() > 0


func open_modal(node: Control) -> void:
	_modal_layer.add_child(node)
