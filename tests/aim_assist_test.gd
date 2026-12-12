extends Node
## Elara's stick throws lock onto the nearest foe: she turns to face it and the
## stick flies at it, from the keyboard, a controller or the touch button.
## Close snakes are hit, a bush or wall behind her no longer eats the throw,
## a held direction picks between two foes, and foes behind walls are skipped.
##   godot --headless --fixed-fps 60 --path . res://tests/aim_assist_test.tscn

const O := Vector2(-6000, -6000)   # empty ground far outside the map

var fails := 0
var _walls: Array[Node] = []


func _check(ok: bool, what: String) -> void:
	printerr(("PASS " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _action(action: String, pressed: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = pressed
	e.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(e)


func _pad(index: int, pressed: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = index
	e.pressed = pressed
	Input.parse_input_event(e)


func _wall(center: Vector2, size: Vector2) -> void:
	var b := StaticBody2D.new()
	b.collision_layer = Combat.LAYER_WORLD
	b.collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	b.add_child(cs)
	b.position = center
	Game.level.world.add_child(b)
	_walls.append(b)


func _snake(at: Vector2, frozen := true) -> Enemy:
	var s: Enemy = Game.level.spawn("snake", at, {"ambush": false, "max_hp": 99})
	if frozen:
		s.set_physics_process(false)
	return s


func _clear() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()
	for w in _walls:
		w.queue_free()
	_walls.clear()
	await _frames(3)


## Put Elara at O facing `face`, then throw once with `how` (key | pad | touch).
func _throw(face: Vector2, how := "key") -> void:
	var p: Player = Game.player
	p.global_position = O
	p.reset_physics_interpolation()
	p.velocity = Vector2.ZERO
	p.state = Player.State.MOVE
	p.iframes = 99.0
	p.set_facing(face)
	await _frames(3)
	match how:
		"pad":
			_pad(JOY_BUTTON_X, true)
			await _frames(2)
			_pad(JOY_BUTTON_X, false)
		"touch":
			UI.touch._press("attack", 7)
			await _frames(2)
			UI.touch._release_button(7)
		_:
			_action("attack", true)
			await _frames(2)
			_action("attack", false)
	await _frames(50)


func _ready() -> void:
	if get_tree().current_scene == self:
		var d := Node.new()
		d.set_script(get_script())
		d.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child.call_deferred(d)
		return
	var profile := "KnateAimAssistTest" + str(Time.get_ticks_usec())
	ProjectSettings.set_setting("application/config/custom_user_dir_name", profile)
	if not OS.get_user_data_dir().ends_with(profile):
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
	Game._reset_progress()
	for f in ["prologue_done", "clearing_intro", "falls_intro", "maze_intro"]:
		Game.set_flag(f)
	Game.goto_level("maze", "start", 0.01)
	await _frames(20)
	while Game.transitioning or Game.level == null or Game.level.level_id != "maze":
		await get_tree().physics_frame
	var n := 0
	while Director.busy and n < 2000:
		await get_tree().physics_frame
		n += 1
	await _frames(30)
	var p: Player = Game.player
	_check(p != null and p.throws_sticks, "Elara is the player in the Berry Maze")
	# Only Elara's own throws should count, so send her companion home.
	if is_instance_valid(Game.level.buddy):
		Game.level.buddy.queue_free()
	await _clear()

	# 1) A snake close by at an angle, Elara looking the other way.
	var s := _snake(O + Vector2(95, 70))
	await _throw(Vector2.LEFT)
	_check(s.hp < 99, "a close snake at an angle is hit while Elara faces away (hp %d)" % s.hp)
	_check(p.facing.x > 0.5 and p.facing.y > 0.2, "Elara turns to face the snake she throws at")
	await _clear()

	# 2) Right up against a snake.
	s = _snake(O + Vector2(-30, 25))
	await _throw(Vector2.UP)
	_check(s.hp < 99, "a snake touching Elara is hit")
	await _clear()

	# 3) A wall just behind Elara's head no longer swallows the throw.
	_wall(O + Vector2(0, -52), Vector2(260, 40))
	s = _snake(O + Vector2(260, 0))
	await _throw(Vector2.RIGHT)
	_check(s.hp < 99, "a wall behind Elara's head does not stop a throw along the ground")
	await _clear()

	# 4) But a wall between Elara and the snake still blocks it, and the lock
	#    skips that snake for one she can reach.
	_wall(O + Vector2(70, 0), Vector2(24, 260))
	var hidden := _snake(O + Vector2(150, 0))
	var open := _snake(O + Vector2(0, 280))
	await _throw(Vector2.RIGHT)
	_check(hidden.hp == 99 and open.hp < 99, "a snake behind a wall is skipped for one in the open (%d, %d)" % [hidden.hp, open.hp])
	await _clear()

	# 5) Nearest wins, but a held direction picks the foe on that side.
	var left := _snake(O + Vector2(-150, 0))
	var right := _snake(O + Vector2(230, 0))
	await _throw(Vector2.DOWN)
	_check(left.hp < 99 and right.hp == 99, "with no direction held the nearest snake is hit (%d, %d)" % [left.hp, right.hp])
	left.hp = 99
	Input.action_press("move_right")
	await _throw(Vector2.DOWN)
	Input.action_release("move_right")
	_check(right.hp < 99 and left.hp == 99, "holding right picks the snake on the right")
	await _clear()

	# 6) No foe nearby: the throw goes where Elara faces.
	await _throw(Vector2.UP)
	_check(p.facing.y < -0.9, "with nobody to lock onto Elara throws where she faces")

	# 7) Controller attack button.
	s = _snake(O + Vector2(-110, -90))
	await _throw(Vector2.RIGHT, "pad")
	_check(s.hp < 99, "the controller's attack button locks on too")
	await _clear()

	# 8) Touch attack button.
	Settings.show_touch_controls = true
	UI.refresh_touch()
	await _frames(3)
	s = _snake(O + Vector2(80, -130))
	await _throw(Vector2.DOWN, "touch")
	_check(s.hp < 99, "the touch Attack button locks on too")
	Settings.show_touch_controls = false
	UI.refresh_touch()
	await _clear()

	# 9) A live snake chasing and lunging at Elara: every throw lands.
	s = _snake(O + Vector2(160, 120), false)
	s.home = O + Vector2(160, 120)
	var landed := 0
	for i in 6:
		var before := s.hp
		_action("attack", true)
		await _frames(2)
		_action("attack", false)
		p.iframes = 99.0
		await _frames(45)
		if s.hp < before:
			landed += 1
	_check(landed >= 5, "throws at a moving, lunging snake land (%d/6)" % landed)
	await _clear()

	printerr("aim assist test: %d failure(s)" % fails)
	get_tree().quit(1 if fails > 0 else 0)
