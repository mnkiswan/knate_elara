extends Node
## Test driver — lives under the root so it survives scene changes.
## Developer test runner (not part of the shipped game flow).
## Usage:  godot --path . res://tests/runner.tscn -- level=clearing flags=a,b shots=2,6,10 out=/tmp/x auto=1
## Jumps to a level, optionally auto-advances dialogue, captures screenshots.

var args := {}
var _auto := false
var _acc := 0.0
var _bot := false
var _bot_t := 0.0
var _goal = null
var _talked := {}
var _astar: AStarGrid2D
var _astar_level: Node = null
var _path: PackedVector2Array = []
var _path_t := 0.0
var _grid_t := 0.0
const CELL := 48.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_auto = args.get("auto", "0") == "1"
	_bot = args.get("bot", "0") == "1"
	if args.has("goal"):
		var g := str(args.goal).split(":")
		_goal = Vector2(float(g[0]), float(g[1]))
	for f in str(args.get("flags", "")).split(",", false):
		Game.set_flag(f)
	for q in str(args.get("done", "")).split(",", false):
		Quests.start(q, q, q)
		Quests.complete(q)
	await get_tree().process_frame
	var lvl: String = args.get("level", "")
	if lvl == "title":
		get_tree().change_scene_to_file("res://scenes/main/title.tscn")
	elif lvl != "":
		Game.current_level_id = ""
		Game.goto_level(lvl, args.get("spawn", "start"), 0.05)
	if args.has("call"):
		var cs := str(args.call).split("@")
		get_tree().create_timer(float(cs[1]), true, false, true).timeout.connect(func() -> void:
			var sc := get_tree().current_scene
			if sc and sc.has_method(cs[0]):
				sc.call(cs[0]))
	if args.has("pause"):
		get_tree().create_timer(float(args.pause), true, false, true).timeout.connect(func() -> void: UI.open_pause())
	if args.has("settings"):
		get_tree().create_timer(float(args.settings), true, false, true).timeout.connect(func() -> void: UI.open_modal(Menus.settings(func() -> void: pass)))
	var out: String = args.get("out", "/tmp/shot")
	var last := 0.0
	for s in str(args.get("shots", "3")).split(",", false):
		var at := float(s)
		await get_tree().create_timer(at - last, true, false, true).timeout
		last = at
		if args.has("teleport") and Game.player and not args.has("_tp_done"):
			args["_tp_done"] = true
			var p := str(args.teleport).split(":")
			Game.player.global_position = Vector2(float(p[0]), float(p[1]))
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s_%s.png" % [out, s])
		print("SHOT ", out, "_", s, "  level=", Game.current_level_id, " busy=", Director.busy, " player=", Game.player.global_position if Game.player else Vector2.ZERO, " quests=", Quests.active(), " blocks=", get_tree().get_nodes_in_group("push_blocks").map(func(b): return b.global_position), " enemies=", get_tree().get_nodes_in_group("enemies").size(), " flags=", Game.flags.keys(), " hud=", UI.hud.size, " qb=", UI.hud._quest_box.get_global_rect(), " hints=", UI.hud._hints.get_global_rect())
	get_tree().quit()


func _physics_process(delta: float) -> void:
	if args.get("god", "0") == "1" and Game.player:
		Game.player.set("hp", Game.player.get("max_hp"))
		Game.player.set("iframes", 0.0)
	if args.has("hold") and Game.player and not Director.busy:
		Input.action_press(str(args.hold))
	if not _bot or Game.player == null or not is_instance_valid(Game.player):
		return
	for a in ["move_left", "move_right", "move_up", "move_down", "attack", "interact"]:
		Input.action_release(a)
	var fg := _fishing()
	if fg:
		_fish_bot(fg)
		return
	if Director.busy:
		return
	var p: Node2D = Game.player
	var tgt: Node2D = Combat.nearest_enemy_of(p, 99999.0)
	var to := Vector2.ZERO
	var inter: Node2D = null
	if tgt == null:
		var best := 1e9
		for n in get_tree().get_nodes_in_group("interactables"):
			if _talked.get(n.get_instance_id(), 0) >= 2:
				continue
			if n.get("enabled") and not (n.get_parent() is NPC and n.get_parent().get("custom_talk") == false and args.get("talk_all", "0") != "1"):
				var d := p.global_position.distance_to(n.global_position)
				if d < best:
					best = d
					inter = n
	var nav_goal = null
	if tgt:
		to = tgt.global_position - p.global_position
		if to.length() > 260.0:
			nav_goal = tgt.global_position
	elif inter:
		to = inter.global_position - p.global_position
		if to.length() < float(inter.get("radius")) * 0.8:
			_bot_t -= delta
			if _bot_t <= 0.0:
				_bot_t = 0.6
				Input.action_press("interact")
				if inter.get_parent() is NPC:
					_talked[inter.get_instance_id()] = _talked.get(inter.get_instance_id(), 0) + 1
				print("BOT interact ", inter.get_parent().name, " focus=", p.get("_focus"), " ctrl=", p.get("controls_enabled"), " state=", p.get("state"))
			return
	elif _goal != null:
		to = _goal - p.global_position
	else:
		for ex in get_tree().get_nodes_in_group("_exits"):
			pass
		var exits := get_tree().current_scene.get_node_or_null("Exits")
		if exits:
			for ex in exits.get_children():
				if ex.get("enabled"):
					to = ex.global_position - p.global_position
					nav_goal = ex.global_position
					break
	if inter and to.length() > 200.0:
		nav_goal = inter.global_position
	if _goal != null and tgt == null and inter == null:
		nav_goal = _goal
	if nav_goal == null and tgt == null and inter == null and Game.objective != null:
		nav_goal = Game.objective
	if args.get("autosolve", "0") == "1" and Quests.is_active("pylons") and get_tree().current_scene.has_method("_debug_solve"):
		get_tree().current_scene.call("_debug_solve")
	if nav_goal != null:
		to = _nav_dir(p.global_position, nav_goal) * 400.0
	if to.length() > 110.0:
		var n := to.normalized()
		if n.x < -0.3: Input.action_press("move_left")
		if n.x > 0.3: Input.action_press("move_right")
		if n.y < -0.3: Input.action_press("move_up")
		if n.y > 0.3: Input.action_press("move_down")
	if tgt and to.length() < 170.0:
		_bot_t -= delta
		if _bot_t <= 0.0:
			_bot_t = 0.12
			Input.action_press("attack")


func _build_grid() -> void:
	var l: Node = Game.level
	_astar_level = l
	var b: Rect2 = l.get("bounds")
	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(int(b.position.x / CELL), int(b.position.y / CELL), int(b.size.x / CELL) + 1, int(b.size.y / CELL) + 1)
	_astar.cell_size = Vector2(CELL, CELL)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	var space := (l as Node2D).get_world_2d().direct_space_state
	var q := PhysicsShapeQueryParameters2D.new()
	var c := CircleShape2D.new()
	c.radius = 30.0
	q.shape = c
	q.collision_mask = Combat.LAYER_WORLD | Combat.LAYER_BLOCK
	for x in range(_astar.region.position.x, _astar.region.end.x):
		for y in range(_astar.region.position.y, _astar.region.end.y):
			q.transform = Transform2D(0.0, Vector2(x, y) * CELL + Vector2(CELL, CELL) * 0.5)
			if not space.intersect_shape(q, 1).is_empty():
				_astar.set_point_solid(Vector2i(x, y), true)


func _cell(p: Vector2) -> Vector2i:
	var c := Vector2i(int(floor(p.x / CELL)), int(floor(p.y / CELL)))
	c.x = clampi(c.x, _astar.region.position.x, _astar.region.end.x - 1)
	c.y = clampi(c.y, _astar.region.position.y, _astar.region.end.y - 1)
	return c


func _nearest_free(c: Vector2i) -> Vector2i:
	if not _astar.is_point_solid(c):
		return c
	for r in range(1, 8):
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				var n := c + Vector2i(dx, dy)
				if _astar.region.has_point(n) and not _astar.is_point_solid(n):
					return n
	return c


func _nav_dir(from: Vector2, to: Vector2) -> Vector2:
	_grid_t -= get_physics_process_delta_time()
	if Game.level != _astar_level or _astar == null or _grid_t <= 0.0:
		_grid_t = 6.0
		_build_grid()
	_path_t -= get_physics_process_delta_time()
	if _path.is_empty() or _path_t <= 0.0 or _path[-1].distance_to(to) > CELL * 2:
		_path_t = 0.5
		_path = _astar.get_point_path(_nearest_free(_cell(from)), _nearest_free(_cell(to)), true)
	while _path.size() > 1 and from.distance_to(_path[0] + Vector2(CELL, CELL) * 0.5) < CELL * 0.9:
		_path.remove_at(0)
	if _path.is_empty():
		return (to - from).normalized()
	return ((_path[0] + Vector2(CELL, CELL) * 0.5) - from).normalized()


func _fishing() -> Node:
	var g := get_tree().get_nodes_in_group("fishing_game")
	return g[0] if not g.is_empty() else null


func _ev(action: String, pressed: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = pressed
	Input.parse_input_event(e)


func _fish_bot(fg: Node) -> void:
	var st: int = fg.get("_stage")
	if st == 1:
		_ev("interact", true)
	elif st == 2:
		var zone_mid: float = fg.get("_zone_y") + 75.0 + float(fg.get("_zone_v")) * 0.18
		var fish_y: float = fg.get("_fish_y") * (520.0 - 70.0) + 7.0 + 28.0
		_ev("interact", fish_y < zone_mid)
	else:
		_ev("interact", false)


func _process(delta: float) -> void:
	if not _auto:
		return
	_acc += delta
	if _acc > 0.3:
		_acc = 0.0
		var e := InputEventAction.new()
		e.action = "advance"
		e.pressed = true
		Input.parse_input_event(e)
		var e2 := InputEventAction.new()
		e2.action = "advance"
		e2.pressed = false
		Input.parse_input_event(e2)
