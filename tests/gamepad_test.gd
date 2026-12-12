extends Node
## Controller support: button names follow the pad, menus regain focus from
## the pad, the stick moves the player and the triggers pick a bound soul.
##   godot --headless --fixed-fps 60 --path . res://tests/gamepad_test.tscn

var fails := 0


func _check(ok: bool, what: String) -> void:
	printerr(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _button(index: int, pressed: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = index
	e.pressed = pressed
	Input.parse_input_event(e)


func _tap(index: int) -> void:
	_button(index, true)
	await _frames(2)
	_button(index, false)
	await _frames(2)


func _axis(axis: int, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 0
	e.axis = axis
	e.axis_value = value
	Input.parse_input_event(e)


func _ready() -> void:
	if get_tree().current_scene == self:
		var d := Node.new()
		d.set_script(get_script())
		d.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child.call_deferred(d)
		return
	var profile := "KnateGamepadTest" + str(Time.get_ticks_usec())
	ProjectSettings.set_setting("application/config/custom_user_dir_name", profile)
	if not OS.get_user_data_dir().ends_with(profile):
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
	get_tree().change_scene_to_file("res://scenes/main/title.tscn")
	await _frames(30)

	# Title menu: first pad press switches every prompt to pad names.
	await _tap(JOY_BUTTON_DPAD_DOWN)
	_check(UI.using_gamepad, "a pad press switches prompts to the controller")
	_check(UI.key_label("attack") == "X" and UI.key_label("interact") == "A", "Xbox names by default (attack=%s)" % UI.key_label("attack"))
	_check(UI.key_label("grimoire_next") == "RT", "soul switching is shown on RT")
	_check(ProjectSettings.get_setting("physics/common/physics_interpolation"), "physics interpolation is on")

	# Focus lost to a mouse click: the next D-pad press puts it back.
	get_viewport().gui_release_focus()
	await _tap(JOY_BUTTON_DPAD_DOWN)
	_check(get_viewport().gui_get_focus_owner() != null, "the D-pad restores menu focus")

	# A key press flips prompts back to the keyboard.
	var k := InputEventKey.new()
	k.physical_keycode = KEY_S
	k.pressed = true
	Input.parse_input_event(k)
	await _frames(2)
	_check(not UI.using_gamepad and UI.key_label("attack") == "J", "the keyboard takes prompts back")
	k.pressed = false
	Input.parse_input_event(k)

	# Into a level: the left stick walks.
	Game.goto_level("falls")
	var ok := false
	for i in 600:
		await get_tree().physics_frame
		if is_instance_valid(Game.player) and Game.level and not Game.transitioning and not Director.busy:
			ok = true
			break
	_check(ok, "a level loads on the worker thread and spawns the player")
	if not ok:
		return _finish()
	# Let the arrival conversation play out.
	var calm := 0
	for i in 1500:
		await get_tree().physics_frame
		if UI.dialogue.get("_waiting"):
			UI.dialogue.advanced.emit()
		calm = calm + 1 if not Director.busy else 0
		if calm > 30:
			break
	var p: Node2D = Game.player
	if p.get("controls_enabled") != null:
		p.set("controls_enabled", true)
	var start := p.global_position
	_axis(JOY_AXIS_LEFT_X, 1.0)
	await _frames(40)
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_check(p.global_position.x - start.x > 60.0, "the left stick moves the player (dx=%.0f)" % (p.global_position.x - start.x))

	# Trigger cycling is shared by summoner characters. This test level uses
	# Elara, so enable the Grimoire capability on the test player and bind two
	# Castle-book souls. Bind the initial selection as well as both alternatives,
	# so forward and backward cycling are tested from a valid selected soul.
	# The current level is Episode I, not the Snow campaign.
	p.set("can_summon", true)
	Game.set_flag("bound_dead_swordsman", true)
	Game.set_flag("bound_dead_archer", true)
	Game.set_flag("bound_dead_spearman", true)
	Game.set_flag("castle_summon", "dead_swordsman")
	await _frames(2)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _frames(3)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _frames(3)
	_check(Game.flag("castle_summon") == "dead_archer", "RT picks the next soul (%s)" % Game.flag("castle_summon"))
	_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await _frames(3)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await _frames(3)
	_check(Game.flag("castle_summon") == "dead_swordsman", "LT picks the previous soul (%s)" % Game.flag("castle_summon"))

	# Start opens the pause menu with focus on a button; B closes it.
	await _tap(JOY_BUTTON_START)
	await _frames(10)
	_check(UI.menu_open() and get_viewport().gui_get_focus_owner() != null, "Start pauses with a focused button")
	await _tap(JOY_BUTTON_B)
	await _frames(10)
	_check(not get_tree().paused, "B backs out of the pause menu")
	await _tap(JOY_BUTTON_START)
	await _frames(10)
	var focused := get_viewport().gui_get_focus_owner() as Button
	_check(focused != null and focused.text == "Resume", "pause opens on Resume")
	await _tap(JOY_BUTTON_A)
	await _frames(10)
	_check(not get_tree().paused, "A presses the focused menu button")
	_finish()


func _finish() -> void:
	printerr("gamepad_test: %d failure(s)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
