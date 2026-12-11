extends RefCounted

const CELL := 82.0
const CLEARANCE := 25.0
var _grid: AStarGrid2D


func invalidate() -> void:
	_grid = null


func next_point(walls: StaticBody2D, bounds: Rect2, from: Vector2, target: Vector2) -> Vector2:
	var space := walls.get_world_2d().direct_space_state
	if _line_clear(space, from, target):
		return target
	if _grid == null:
		_build_grid(walls, bounds)
	var start := _near_cell(from)
	var finish := _near_cell(target)
	if not _grid.is_in_boundsv(start) or not _grid.is_in_boundsv(finish):
		return target
	var route := _grid.get_point_path(start, finish)
	for i in range(route.size() - 1, 0, -1):
		if from.distance_to(route[i]) >= CELL * 0.7 and _line_clear(space, from, route[i]):
			return route[i]
	return target


func _line_clear(space: PhysicsDirectSpaceState2D, from: Vector2, target: Vector2) -> bool:
	var side := from.direction_to(target).orthogonal() * CLEARANCE
	for offset in [Vector2.ZERO, side, -side]:
		var query := PhysicsRayQueryParameters2D.create(from + offset, target + offset, Combat.LAYER_WORLD)
		if not space.intersect_ray(query).is_empty():
			return false
	return true


func _build_grid(walls: StaticBody2D, bounds: Rect2) -> void:
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(Vector2i.ZERO, Vector2i((bounds.size / CELL).ceil()))
	_grid.cell_size = Vector2.ONE * CELL
	_grid.offset = Vector2.ONE * CELL * 0.5
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	var border := (walls.get_child(0) as CollisionPolygon2D).polygon
	var obstacles: Array[Rect2] = []
	for node in walls.get_children():
		if node is CollisionShape2D and not node.disabled and node.shape is RectangleShape2D:
			obstacles.append((node.transform * node.shape.get_rect()).grow(CLEARANCE))
	for y in _grid.region.size.y:
		for x in _grid.region.size.x:
			var cell := Vector2i(x, y)
			var point := _grid.get_point_position(cell)
			var blocked := false
			for direction in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				if not Geometry2D.is_point_in_polygon(point + direction * CLEARANCE, border):
					blocked = true
					break
			if not blocked:
				for obstacle in obstacles:
					if obstacle.has_point(point):
						blocked = true
						break
			_grid.set_point_solid(cell, blocked)


func _near_cell(point: Vector2) -> Vector2i:
	var origin := Vector2i((point / CELL).floor())
	var closest := Vector2i(-1, -1)
	var distance := INF
	for y in range(-2, 3):
		for x in range(-2, 3):
			var cell := origin + Vector2i(x, y)
			if not _grid.is_in_boundsv(cell) or _grid.is_point_solid(cell):
				continue
			var separation := point.distance_squared_to(_grid.get_point_position(cell))
			if separation < distance:
				distance = separation
				closest = cell
	return closest
