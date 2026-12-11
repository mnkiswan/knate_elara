@tool
extends GraphEdit

func _get_connection_line(a: Vector2, b: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array([a])
	if b.x < a.x + 24:
		# Return wires turn into the gap below a row instead of crossing card labels.
		var lane := maxf(a.y, b.y) + 64.0
		if absf(a.y - b.y) > 165.0:
			lane = (a.y + b.y) * 0.5
		var corners := PackedVector2Array([a, a + Vector2.RIGHT * 38,
			Vector2(a.x + 38, lane), Vector2(b.x - 38, lane),
			Vector2(b.x - 38, b.y), b])
		for i in range(1, corners.size() - 1):
			var c := corners[i]
			var start := c.move_toward(corners[i-1], 10)
			var finish := c.move_toward(corners[i+1], 10)
			points.append(start)
			for j in range(1, 6):
				points.append(start.bezier_interpolate(c, c, finish, j/5.0))
			if i == 2:
				var dir := c.direction_to(corners[i+1])
				_arrow(points, c.lerp(corners[i+1], 0.45), dir)
		points.append(b)
	else:
		var reach := clampf((b.x - a.x)*0.45, 32, 250)
		var c := a + Vector2.RIGHT*reach
		var d := b + Vector2.LEFT*reach
		for i in range(1, 33):
			var t := i/32.0
			var p := a.bezier_interpolate(c,d,b,t)
			points.append(p)
			if i == 19:
				_arrow(points,p,a.bezier_derivative(c,d,b,t).normalized())
	return points

func _arrow(points: PackedVector2Array, tip: Vector2, dir: Vector2) -> void:
	points.append(tip)
	points.append(tip-dir*13+dir.orthogonal()*6)
	points.append(tip)
	points.append(tip-dir*13-dir.orthogonal()*6)
	points.append(tip)
