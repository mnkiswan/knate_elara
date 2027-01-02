extends Node2D
## Day 1 storm. Keep splash hits on the road and water, away from roofs and hedges.
var fountain := Vector2(5675, 2534)
var ground := [Rect2(5440, 0, 530, 2220), Rect2(6120, 1510, 3610, 640)]
var rain := 0.0
var drops: Array[Vector2] = []
var rings: Array[Vector3] = []
var rng := RandomNumberGenerator.new()


func _on_ground(point: Vector2) -> bool:
	for patch in ground:
		if patch.has_point(point):
			return true
	return false


func _process(delta: float) -> void:
	if rings.is_empty() and rain == 0:
		return
	if rain > 0:
		var view := get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()
		var area := view.grow(90)
		var wind := Vector2(420 + 490 * Audio.gust_strength, 1360)
		while drops.size() < 620 * rain:
			drops.append(area.position + Vector2(rng.randf(), rng.randf()) * area.size)
		for i in drops.size():
			var p := drops[i] + wind * delta * (0.76 + 0.15 * (i % 4))
			drops[i] = area.position + (p - area.position).posmodv(area.size)
		for i in floori(delta * 135 + rng.randf()):
			if rng.randf() > rain:
				continue
			var p := view.position + Vector2(rng.randf(), rng.randf()) * view.size
			_spawn_ring(view, p)
	for i in range(rings.size() - 1, -1, -1):
		rings[i].z += delta
		if rings[i].z >= 0.63:
			rings.remove_at(i)
	queue_redraw()


func _spawn_ring(view: Rect2, p: Vector2) -> void:
	var pool := (p - fountain) / Vector2(300, 146)
	if view.has_point(fountain) and rng.randf() < 0.35:
		p = fountain + Vector2.from_angle(rng.randf() * TAU) * Vector2(240, 94) * rng.randf_range(0.64, 0.96)
	elif pool.length() < 1.2 or not _on_ground(p):
		return
	rings.append(Vector3(p.x, p.y, 0))


func _is_water(point: Vector2) -> bool:
	return point.distance_to(fountain) < 310


func _draw() -> void:
	for ring in rings:
		var center := Vector2(ring.x, ring.y)
		var t := ring.z / 0.63
		var water := _is_water(center)
		draw_set_transform(center, 0, Vector2(1, 0.44))
		if water:
			draw_arc(Vector2.ZERO, 3 + t * 59, 0, TAU, 28, Color(0.78, 0.97, 1, 1 - t * t), 4, true)
			draw_arc(Vector2.ZERO, 1 + t * 36, 0, TAU, 24, Color(0.8, 1, 1, 0.75 * (1 - t)), 2.5, true)
		else:
			draw_arc(Vector2.ZERO, 2 + t * 22, 0, TAU, 20, Color(0.78, 0.94, 1, (1 - t) * 0.46), 2.5, true)
	draw_set_transform(Vector2.ZERO)
	if rain > 0:
		var view := get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()
		draw_rect(view.grow(5), Color(0.08, 0.13, 0.28, rain * 0.19))
		var streak := Vector2(10 + 12 * Audio.gust_strength, 32)
		for layer in 2:
			var lines := PackedVector2Array()
			for i in range(layer, drops.size(), 2):
				lines.append(drops[i])
				lines.append(drops[i] + streak * (0.55 + 0.18 * (i % 5)))
			if not lines.is_empty():
				draw_multiline(lines, Color(0.75, 0.88, 1, 0.24 + layer * 0.15), 1.2 + layer * 0.65)
