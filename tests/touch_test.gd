extends Node
## Developer test: simulates a phone player with real InputEventScreenTouch
## events (Godot turns them into fake mouse clicks, just like Android).
## Run:  godot --path . res://tests/touch_test.tscn -- out=<prefix>
## Prints PASS/FAIL lines and quits.

var out := "user://touch"
var fails := 0


func _ready() -> void:
	var profile := "KnateTouchTest" + str(Time.get_ticks_usec())
	ProjectSettings.set_setting("application/config/custom_user_dir_name", profile)
	if not OS.get_user_data_dir().ends_with(profile):
		printerr("FAIL could not isolate touch-test save directory")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
	if get_tree().current_scene == self:
		# Survive level changes: run from a copy parented to the root.
		var d := Node.new()
		d.set_script(get_script())
		d.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child.call_deferred(d)
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	printerr(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _touch(idx: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = pos
	e.pressed = pressed
	get_viewport().push_input(e, true)


func _drag(idx: int, pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = idx
	e.position = pos
	get_viewport().push_input(e, true)


func _btn_center(action: String) -> Vector2:
	var n: Control = UI.touch._buttons[action].node
	return n.position + n.size / 2.0


func _shot(tag: String) -> void:
	if DisplayServer.get_name() == "headless": return
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, tag])


func _run() -> void:
	Settings.show_touch_controls = true
	for f in ["abducted", "has_sword", "path_intro", "seen_path"]:
		Game.set_flag(f)
	Game.goto_level("path", "start", 0.05)
	await get_tree().create_timer(2.5).timeout
	UI.refresh_touch()
	await _frames(10)
	var p: Player = Game.player
	_check(UI.touch.visible and UI.touch.modulate.a > 0.5, "touch controls visible in gameplay")
	_check(InputMap.action_get_events("attack").all(func(e): return not (e is InputEventMouseButton)), "attack has no mouse binding in touch mode")

	# 1) Move with the joystick: must walk, must never attack
	var start := p.global_position
	var attacked := false
	var c := Vector2(320, 820)
	_touch(0, c, true)
	await _frames(2)
	for i in 60:
		_drag(0, c + Vector2(minf(140.0, i * 6.0), 0))
		await get_tree().process_frame
		if p.state == Player.State.ATTACK:
			attacked = true
	_shot("move")
	_touch(0, c + Vector2(140, 0), false)
	await _frames(5)
	_check(p.global_position.x - start.x > 80.0, "joystick moves the player (dx=%.0f)" % (p.global_position.x - start.x))
	_check(not attacked, "touching the joystick does not attack")

	# 2) Tap empty right-side screen: no attack
	_touch(1, Vector2(1300, 300), true)
	await _frames(3)
	var tapped_attack := p.state == Player.State.ATTACK
	_touch(1, Vector2(1300, 300), false)
	await _frames(5)
	_check(not tapped_attack, "tapping empty screen does not attack")

	# 3) Attack button attacks
	var ab := _btn_center("attack")
	_touch(2, ab, true)
	await _frames(3)
	var did_attack := p.state == Player.State.ATTACK
	_touch(2, ab, false)
	await get_tree().create_timer(0.8).timeout
	_check(did_attack, "Attack button attacks")

	# 4) Move + attack at the same time (multi-touch)
	_touch(0, c, true)
	await _frames(2)
	_drag(0, c + Vector2(0, 140))
	await _frames(2)
	_touch(3, ab, true)
	await _frames(3)
	var both := p.state == Player.State.ATTACK and p._input_vector().y > 0.9
	var attack_y := p.global_position.y
	_touch(3, ab, false)
	await get_tree().create_timer(0.55).timeout
	_check(p.global_position.y > attack_y + 10.0, "held stick moves the player through attack recovery")
	_touch(0, c + Vector2(0, 140), false)
	await get_tree().create_timer(0.8).timeout
	_check(both, "joystick + Attack work together")
	_check(UI.touch.movement_vector().is_zero_approx(), "releasing the stick clears movement")

	var dash := _btn_center("dash")
	_touch(5, dash, true)
	await _frames(3)
	_check(p.state == Player.State.DASH, "Dash starts with a tap")
	_touch(5, dash, false)
	await _frames(45)

	# During dinner the main HUD is hidden, including during free movement.
	UI.hud_visible(false)
	p.kitchen_walk = true
	UI.touch.kitchen_walk(true)
	await _frames(3)
	_touch(0, c, true)
	_drag(0, c + Vector2(140, 0))
	await _frames(2)
	_check(UI.touch.visible and p._input_vector().x > 0.9, "kitchen stick works with hidden HUD")
	_check(UI.touch._buttons["interact"].node.visible and not UI.touch._buttons["attack"].node.visible, "kitchen offers Use without combat")
	UI.touch.kitchen_walk(false)
	_check(UI.touch.movement_vector().is_zero_approx() and not UI.touch.visible, "entering recipe clears stick")
	_touch(0, c, false)
	p.kitchen_walk = false
	UI.hud_visible(true)

	# 5) Interact button talks to Corvin (and does not swing the sword)
	p.global_position = Vector2(2330 + 130, 1235 + 20)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await get_tree().create_timer(0.6).timeout
	_check(p.get("_focus") != null, "Corvin is in reach")
	_shot("focus")
	var ib := _btn_center("interact")
	_touch(4, ib, true)
	await _frames(3)
	var swung := p.state == Player.State.ATTACK
	_touch(4, ib, false)
	await get_tree().create_timer(0.8).timeout
	_shot("talk")
	_check(Director.busy and UI.dialogue._panel.visible, "Interact button starts the conversation")
	_check(not swung, "Interact button does not attack")

	# 6) Tap anywhere advances dialogue
	var before := UI.dialogue._text.text
	for i in 3:
		_touch(5, Vector2(960, 900), true)
		await _frames(2)
		_touch(5, Vector2(960, 900), false)
		await get_tree().create_timer(0.35).timeout
	_check(UI.dialogue._text.text != before, "tapping advances dialogue")
	printerr("TOUCH TEST DONE fails=", fails)
	get_tree().quit(1 if fails > 0 else 0)
