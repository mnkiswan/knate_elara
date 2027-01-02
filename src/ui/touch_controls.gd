class_name TouchControls
extends Control
## On-screen controls for phones/tablets.
##
## * Left side: floating joystick. Touch anywhere on the left of the screen and
##   drag; the stick appears under your thumb. Rests faintly bottom-left.
## * Right side: big action buttons in a thumb arc (Attack, Dash, Interact,
##   Summon, Drink) + Pause top-right. Buttons are hit-tested here (true
##   multi-touch: move + attack at the same time) and give visual feedback.
## * Interact lights up and shows what it will do ("Talk", "Fish"…) only when
##   something is in reach; Summon / Drink appear only when usable.
##
## Android turns every touch into a fake mouse click. Gameplay actions with
## mouse bindings (Attack = left click, Dash = right click) are unbound while
## touch controls are on, so tapping the screen never attacks by accident.

const STICK_RADIUS := 102.0
const DEAD_ZONE := 0.10
const MARGIN := 70.0

var kitchen_mode := false

func kitchen_walk(enabled: bool) -> void:
	_release_all()
	kitchen_mode = enabled
	for action in _buttons:
		var button: Control = _buttons[action].node
		button.visible = action == "interact" or (not enabled and action in ["attack", "dash", "pause"])
		button.scale = Vector2.ONE
	_layout()
	UI.refresh_touch()


var _stick_touch := -1
var _stick_center := Vector2.ZERO
var _stick_home := Vector2.ZERO
var _stick_vec := Vector2.ZERO
var _base: TextureRect
var _knob: Panel

## action -> {node, size, offset (from bottom-right), label, held_by, icon}
var _buttons := {}
var _touch_to_button := {}   # touch index -> action
var _pressed_vis := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base = TextureRect.new()
	var diameter := int(STICK_RADIUS * 2.0 + 16.0)
	_base.texture = ThemeBuilder._dot(diameter, Color(0.15, 0.08, 0.25, 0.45))
	_base.size = Vector2.ONE * diameter
	_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_base)
	var ring := Panel.new()
	ring.size = _base.size
	ring.add_theme_stylebox_override("panel", ThemeBuilder.panel(Color(0, 0, 0, 0), Color(0.93, 0.78, 0.45, 0.55), diameter / 2, 3, 0))
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base.add_child(ring)
	_knob = Panel.new()
	_knob.size = Vector2(88, 88)
	_knob.add_theme_stylebox_override("panel", ThemeBuilder.panel(Color(0.9, 0.8, 1.0, 0.7), ThemeBuilder.GOLD, 44, 4, 0))
	_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_knob)
	#            action      icon                                offset from bottom-right   size  label
	_add_button("attack", "res://assets/ui/btn_attack.png", Vector2(-230, -230), 230, "Attack")
	_add_button("dash", "res://assets/ui/btn_dash.png", Vector2(-470, -150), 160, "Dash")
	_add_button("interact", "res://assets/ui/btn_interact.png", Vector2(-260, -480), 170, "Interact")
	_add_button("summon", "res://assets/ui/btn_summon.png", Vector2(-470, -390), 150, "Summon")
	_add_button("grimoire_next", "res://assets/ui/grimoire_icon.png", Vector2(-660, -350), 120, "Soul")
	_add_button("drink", "res://assets/ui/heart.png", Vector2(-660, -140), 120, "Drink")
	_add_button("pause", "res://assets/ui/btn_pause.png", Vector2(-110, 0), 110, "", true)
	resized.connect(_layout)
	_layout()


func _add_button(action: String, icon: String, offset: Vector2, size: float, label: String, top := false) -> void:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.size = Vector2(size, size)
	root.pivot_offset = root.size / 2.0
	add_child(root)
	var bg := Panel.new()
	bg.size = root.size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_theme_stylebox_override("panel", ThemeBuilder.panel(Color(0.1, 0.04, 0.16, 0.45), Color(0.93, 0.78, 0.45, 0.6), int(size / 2.0), 3, 0))
	root.add_child(bg)
	var tr := TextureRect.new()
	tr.texture = load(icon)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size = root.size
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if action == "drink":
		tr.size = root.size * 0.62
		tr.position = root.size * 0.19
	root.add_child(tr)
	var lbl: Label = null
	if label != "":
		lbl = ThemeBuilder.label(label, 24, ThemeBuilder.INK, ThemeBuilder.sans_bold, 8)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.size = Vector2(size + 120, 34)
		lbl.position = Vector2(-60, size - 6)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(lbl)
	_buttons[action] = {"node": root, "size": size, "offset": offset, "top": top, "label": lbl, "base_label": label}


func _layout() -> void:
	if _stick_touch >= 0 or not _touch_to_button.is_empty():
		_release_all()
	var vs := get_viewport_rect().size
	var safe := _safe_margins()
	for a in _buttons:
		var b: Dictionary = _buttons[a]
		var n: Control = b.node
		var off: Vector2 = b.offset
		if kitchen_mode and a == "interact":
			off = Vector2(-207, -213)
		var sz: float = b.size
		var x: float = vs.x - safe.z + off.x - sz / 2.0
		var y: float = (safe.y + MARGIN * 0.4 + off.y) if b.top else (vs.y - safe.w + off.y - sz / 2.0)
		n.position = Vector2(x, y)
	_stick_home = Vector2(safe.x + MARGIN + STICK_RADIUS + 40.0, vs.y - safe.w - MARGIN - STICK_RADIUS)
	if _stick_touch == -1:
		_place_stick(_stick_home, _stick_home)


## Left, top, right, bottom margins in viewport pixels (phone notches / rounded corners).
func _safe_margins() -> Vector4:
	var win := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if win.x <= 0 or safe.size.x <= 0 or safe.size.x > win.x:
		return Vector4(MARGIN, 0, MARGIN, 0)
	var k := get_viewport_rect().size.x / float(win.x)
	return Vector4(
		maxf(MARGIN * 0.5, safe.position.x * k),
		safe.position.y * k,
		maxf(MARGIN * 0.5, (win.x - safe.end.x) * k),
		maxf(0.0, (win.y - safe.end.y) * k))


func _place_stick(center: Vector2, knob: Vector2) -> void:
	_base.position = center - _base.size / 2.0
	_knob.position = knob - _knob.size / 2.0


# --------------------------------------------------------------- per frame
func _process(_d: float) -> void:
	if not visible:
		return
	var p := Game.player
	var playing := _can_play()
	modulate.a = move_toward(modulate.a, 1.0 if playing else 0.0, _d * 6.0)
	if not playing and (_stick_touch != -1 or not _touch_to_button.is_empty()):
		_release_all()
	# Joystick: faint at rest, solid while held
	var held := _stick_touch != -1
	_base.modulate.a = move_toward(_base.modulate.a, 0.55 if held else 0.22, _d * 5.0)
	_knob.modulate.a = move_toward(_knob.modulate.a, 0.95 if held else 0.45, _d * 5.0)
	# Context: Interact
	var focus: Node = p.get("_focus") if p else null
	var ib: Dictionary = _buttons["interact"]
	if kitchen_mode:
		ib.node.modulate.a = 1.0
		ib.label.text = "Use"
		return
	var has_focus := is_instance_valid(focus)
	(ib.node as Control).modulate.a = 1.0 if has_focus else 0.4
	if ib.label:
		(ib.label as Label).text = "Use" if has_focus else "Interact"
	if not has_focus and not _pressed_vis.has("interact"):
		ib.node.scale = Vector2.ONE
	if has_focus and not _pressed_vis.has("interact"):
		var s := 1.0 + sin(Time.get_ticks_msec() / 180.0) * 0.05
		(ib.node as Control).scale = Vector2(s, s)
	# Summon only once the Grimoire is awake; dim until the meter is ready
	var sb: Dictionary = _buttons["summon"]
	var can_summon: bool = p != null and bool(p.get("can_summon")) and Game.flag("grimoire_awakened")
	(sb.node as Control).visible = can_summon
	(_buttons["grimoire_next"].node as Control).visible = can_summon and p.available_souls().size() > 1
	(sb.node as Control).modulate.a = 1.0 if Game.necro >= 50.0 else 0.45
	# Drink only with a flask
	var db: Dictionary = _buttons["drink"]
	var water := Game.item_count("water")
	(db.node as Control).visible = water > 0 and p != null and p.get("character_id") == "knate"
	if db.label:
		(db.label as Label).text = "Drink %d/%d" % [water, Game.flask_slots()]
	# Attack hidden while unarmed (e.g. in the dungeon before the sword)
	(_buttons["attack"].node as Control).modulate.a = 1.0 if (p != null and p.get("armed") != false) else 0.35


# --------------------------------------------------------------- input
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if not e.pressed or e.canceled:
			if _touch_to_button.has(e.index):
				_release_button(e.index)
			elif e.index == _stick_touch:
				_stick_touch = -1
				_stick_vec = Vector2.ZERO
				_place_stick(_stick_home, _stick_home)
		elif _can_play():
			if not kitchen_mode and UI.hud._quest_panel.handle_touch(e.position):
				get_viewport().set_input_as_handled()
				return
			if not kitchen_mode and UI.hud.story_map_button_at(e.position):
				UI.toggle_story_map()
				get_viewport().set_input_as_handled()
				return
			var a := _button_at(e.position)
			if a != "":
				_press(a, e.index)
				get_viewport().set_input_as_handled()
			elif _stick_touch == -1 and e.position.x < get_viewport_rect().size.x * 0.55:
				_stick_touch = e.index
				_stick_center = e.position
				_stick_vec = Vector2.ZERO
				_place_stick(e.position, e.position)
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and _can_play():
		var d := event as InputEventScreenDrag
		if d.index == _stick_touch:
			var v := (d.position - _stick_center).limit_length(STICK_RADIUS)
			_place_stick(_stick_center, _stick_center + v)
			var strength := clampf(inverse_lerp(DEAD_ZONE, 1.0, v.length() / STICK_RADIUS), 0.0, 1.0)
			_stick_vec = v.normalized() * strength
			get_viewport().set_input_as_handled()


func movement_vector() -> Vector2:
	return _stick_vec if _can_play() else Vector2.ZERO


func _can_play() -> bool:
	if not is_visible_in_tree() or not is_instance_valid(Game.player) or get_tree().paused or Game.transitioning:
		return false
	return Game.player.kitchen_walk if kitchen_mode else not Director.busy


func _button_at(pos: Vector2) -> String:
	var best := ""
	var best_d := INF
	for a in _buttons:
		var n: Control = _buttons[a].node
		if not n.is_visible_in_tree():
			continue
		var c := n.position + n.size / 2.0
		var r: float = _buttons[a].size * 0.5 + 24.0   # generous hit area
		var dist := pos.distance_to(c)
		if dist <= r and dist < best_d:
			best = a
			best_d = dist
	return best


func _press(action: String, index: int) -> void:
	_touch_to_button[index] = action
	_pressed_vis[action] = true
	var n: Control = _buttons[action].node
	n.scale = Vector2(0.88, 0.88)
	n.modulate = Color(1.3, 1.2, 1.4, n.modulate.a)
	_send(action, true)


func _release_button(index: int) -> void:
	var action: String = _touch_to_button[index]
	_touch_to_button.erase(index)
	if action in _touch_to_button.values():
		return
	_pressed_vis.erase(action)
	var n: Control = _buttons[action].node
	n.create_tween().tween_property(n, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK)
	n.modulate = Color(1, 1, 1, n.modulate.a)
	_send(action, false)


## Feed real action events so `is_action_just_pressed` and `_unhandled_input` both see them.
func _send(action: String, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(ev)


func _release_all() -> void:
	for idx in _touch_to_button.keys():
		_release_button(idx)
	_stick_touch = -1
	_stick_vec = Vector2.ZERO
	_place_stick(_stick_home, _stick_home)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not visible:
		_release_all()
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_release_all()


# --------------------------------------------------------------- mouse binds
static var _saved_mouse := {}


## Unbind mouse clicks from gameplay actions while touch controls are on
## (Android reports every tap as a left click). Restored when turned off.
static func set_touch_mode(on: bool) -> void:
	for action in ["attack", "dash"]:
		if on:
			if _saved_mouse.has(action):
				continue
			var kept := []
			for ev in InputMap.action_get_events(action):
				if ev is InputEventMouseButton:
					kept.append(ev)
					InputMap.action_erase_event(action, ev)
			_saved_mouse[action] = kept
		elif _saved_mouse.has(action):
			for ev in _saved_mouse[action]:
				InputMap.action_add_event(action, ev)
			_saved_mouse.erase(action)
