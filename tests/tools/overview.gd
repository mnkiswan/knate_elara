extends Node
## Developer tool: renders a whole level with walls, exits and markers drawn on top.
##   godot --path . --resolution 2048x2048 res://tests/tools/overview.tscn -- level=forest_farm out=/tmp/x.png
## Add rect=x,y,w,h to frame one part of the map, plain=1 to skip the overlay.

var lvl: Node2D


class Overlay extends Node2D:
	var level: Node2D
	var reach: Dictionary = {}
	func _draw() -> void:
		var font := ThemeDB.fallback_font
		for c: Vector2i in reach:
			draw_rect(Rect2(Vector2(c) * 64.0 + Vector2(26, 26), Vector2(12, 12)), Color(0.2, 1.0, 0.3, 0.8))
		var walls := level.get_node_or_null("Walls")
		if walls:
			for c in walls.get_children():
				if c is CollisionPolygon2D:
					var pts: PackedVector2Array = c.polygon
					var xf: Transform2D = c.global_transform
					var poly := PackedVector2Array()
					for p in pts:
						poly.append(xf * p)
					poly.append(poly[0])
					draw_polyline(poly, Color(1, 0, 0, 0.9), 6.0)
		var exits := level.get_node_or_null("Exits")
		if exits:
			for e in exits.get_children():
				draw_rect(Rect2(e.global_position - Vector2(90, 90), Vector2(180, 180)), Color(0, 0.5, 1, 0.6))
				draw_string(font, e.global_position + Vector2(-80, -100), "%s>%s" % [e.name, e.get("target_level")], HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color.CYAN)
		var markers := level.get_node_or_null("Markers")
		if markers:
			for m in markers.get_children():
				draw_circle(m.global_position, 18, Color.YELLOW)
				draw_string(font, m.global_position + Vector2(20, 10), str(m.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color.YELLOW)
		var e: Vector2 = level.bounds.end
		for x in range(0, int(e.x) + 1, 512):
			draw_line(Vector2(x, 0), Vector2(x, e.y), Color(1, 1, 1, 0.35), 3)
			draw_string(font, Vector2(x + 6, 50), str(x), HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color.WHITE)
		for y in range(0, int(e.y) + 1, 512):
			draw_line(Vector2(0, y), Vector2(e.x, y), Color(1, 1, 1, 0.35), 3)
			draw_string(font, Vector2(6, y + 50), str(y), HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color.WHITE)


func _ready() -> void:
	if get_tree().current_scene == self:
		var d := Node.new()
		d.set_script(get_script())
		d.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child.call_deferred(d)
		return
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	for f in str(args.get("flags", "village_intro,met_elder,clearing_intro,falls_intro,maze_intro")).split(",", false):
		Game.set_flag(f)
	Game.current_level_id = ""
	Game.goto_level(args.level, "start", 0.01)
	await get_tree().create_timer(2.5).timeout
	var level: Node2D = Game.level
	UI.hud_visible(false)
	UI.vignette(false)
	for p in get_tree().get_nodes_in_group("player"):
		p.visible = false
	var cam: Camera2D = level.camera
	cam.target = null
	cam.follow = false
	cam.position_smoothing_enabled = false
	cam.limit_left = -100000
	cam.limit_top = -100000
	cam.limit_right = 100000
	cam.limit_bottom = 100000
	var size: Vector2 = level.bounds.size
	var vp := get_viewport().get_visible_rect().size
	cam.zoom = Vector2.ONE * minf(vp.x / size.x, vp.y / size.y)
	cam.global_position = level.bounds.get_center()
	if args.has("rect"):
		# Frame one part of the map: rect=x,y,w,h (world px).
		var r := str(args.rect).split(",")
		var area := Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
		cam.zoom = Vector2.ONE * minf(vp.x / area.size.x, vp.y / area.size.y)
		cam.global_position = area.get_center()
	cam.offset = Vector2.ZERO
	var ov := Overlay.new()
	ov.level = level
	ov.z_index = 200
	if args.get("reach", "0") == "1":
		await get_tree().physics_frame
		ov.reach = _flood(level)
		print("REACH ", ov.reach.size(), " water=", ov.reach.has(Vector2i(15, 42)))
	if args.get("plain", "0") != "1":
		level.add_child(ov)
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args.get("out", "/tmp/overview.png"))
	print("OVERVIEW ", args.level, " saved")
	get_tree().quit()


## Cells (64 px) a player-sized circle can reach from the start marker.
func _flood(level: Node2D) -> Dictionary:
	var space := level.get_world_2d().direct_space_state
	var q := PhysicsShapeQueryParameters2D.new()
	var c := CircleShape2D.new()
	c.radius = 22.0
	q.shape = c
	q.collision_mask = Combat.LAYER_WORLD
	var b: Rect2 = level.bounds
	var start := Vector2i((level.marker("start", b.get_center()) / 64.0).floor())
	var seen := {start: true}
	var todo := [start]
	var ray := PhysicsRayQueryParameters2D.new()
	ray.collision_mask = Combat.LAYER_WORLD
	while not todo.is_empty():
		var cur: Vector2i = todo.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = cur + d
			if seen.has(n) or not b.has_point(Vector2(n) * 64.0 + Vector2(32, 32)):
				continue
			q.transform = Transform2D(0.0, Vector2(n) * 64.0 + Vector2(32, 32))
			ray.from = Vector2(cur) * 64.0 + Vector2(32, 32)
			ray.to = q.transform.origin
			if space.intersect_shape(q, 1).is_empty() and space.intersect_ray(ray).is_empty():
				seen[n] = true
				todo.append(n)
	return seen
