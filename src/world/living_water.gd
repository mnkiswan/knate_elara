extends Node2D
## One depth grid drives the surface shader, fish ranges and bank interaction.
const DATA := preload("res://data/water_cells.gd")
const CELL := 10.0
const REACH := 175.0
var depth: Image
var level: Level
var spot: FishingSpot
var _last := Vector2.INF
var _look := Vector2.ZERO


func install(lvl: Level) -> void:
	level = lvl
	name = "LivingWater"
	lvl.add_child(self)
	var snow := lvl.level_id.begins_with("snow_")
	var ground := lvl.get_node_or_null("Ground")
	if snow:
		ground = lvl.get("_ground")
		lvl.move_child(self, ground.get_index() + 1)
	var grid: ImageTexture
	if DATA.MAPS.has(lvl.level_id):
		var spec: Array = DATA.MAPS[lvl.level_id]
		var bytes := Marshalls.base64_to_raw(spec[2]).decompress(spec[0] * spec[1], FileAccess.COMPRESSION_DEFLATE)
		depth = Image.create_from_data(spec[0], spec[1], false, Image.FORMAT_R8, bytes)
		grid = ImageTexture.create_from_image(depth)
		var ducks := 0
		for pool in spec[3]:
			var area := Rect2(pool[0], pool[1], pool[2], pool[3])
			_swimmer("fish", area, snow)
			if ducks < 3 and area.get_area() > 24000 and lvl.level_id in ["forest_bridge", "forest_lake", "forest_south", "home"]:
				_swimmer("duck", area, snow)
				ducks += 1
			if area.get_area() > 42000:
				_swimmer("fish", area, snow)
		if lvl.player:
			spot = FishingSpot.new()
			spot.roaming = true
			spot.name = "BankFishing"
			add_child(spot)
			process_physics_priority = -1
	if lvl.level_id == "falls":
		_spray()
	if lvl.level_id in ["forest_crossroads", "forest_east", "forest_bend"]:
		for prop in lvl.world.get_children():
			if prop is Sprite2D and prop.region_rect.size == Vector2(723, 474):
				for x in [-215, 75]:
					var basin := Rect2(prop.global_position + Vector2(x, -63), Vector2(140, 90))
					var fish := Critter.new()
					fish.kind = "fish"
					fish.area = basin
					fish.position = prop.to_local(basin.get_center())
					prop.add_child(fish)
					fish.z_index = 0
	set_physics_process(spot != null)
	if not ground:
		return
	for child in ground.get_children():
		var s := child as Sprite2D
		if not s or not s.texture:
			continue
		if snow:
			if s.centered or s.texture.get_width() < 1200:
				continue
		elif not s.name.begins_with("Bg"):
			continue
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/heartwood_seasons.gdshader")
		m.set_shader_parameter("season", Life.day() if s.material != null and Life.active() else 0)
		m.set_shader_parameter("breeze", not snow)
		if grid:
			m.set_shader_parameter("depth_map", grid)
			m.set_shader_parameter("water_extent", Vector2(depth.get_size()) * CELL)
		s.material = m


func _spray() -> void:
	var mist := CPUParticles2D.new()
	mist.texture = FX.soft_tex()
	mist.position = Vector2(2390, 442)
	mist.z_index = -35
	mist.amount = 60
	mist.lifetime = 0.85
	mist.preprocess = 1.0
	mist.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	mist.emission_rect_extents = Vector2(79, 8)
	mist.direction = Vector2.UP
	mist.spread = 55.0
	mist.initial_velocity_min = 48
	mist.initial_velocity_max = 118
	mist.gravity = Vector2(0, 230)
	mist.scale_amount_min = 0.04
	mist.scale_amount_max = 0.24
	mist.color_ramp = FX._fade_ramp(Color(0.88, 0.98, 1.0, 0.74))
	add_child(mist)


func _swimmer(kind: String, area: Rect2, snow: bool) -> void:
	var animal := Critter.new()
	animal.kind = kind
	animal.area = area
	animal.position = area.position + area.size * Vector2(randf(), randf())
	add_child(animal)
	if snow:
		animal.z_index = 0


func _physics_process(_delta: float) -> void:
	if spot.casting:
		return
	var p := level.player
	if not is_instance_valid(p) or Director.busy or not p.controls_enabled:
		spot.offer(Vector2.INF)
		_last = Vector2.INF
		return
	if _last.distance_squared_to(p.global_position) < 64 and _look == p.facing:
		return
	_last = p.global_position
	_look = p.facing
	spot.offer(cast_point(_last, _look))


func _wet(pos: Vector2) -> float:
	var cell := Vector2i((pos / CELL).floor())
	if not Rect2i(Vector2i.ZERO, depth.get_size()).has_point(cell):
		return 0.0
	return depth.get_pixelv(cell).r


func cast_point(feet: Vector2, facing: Vector2) -> Vector2:
	# Sample all sides, favouring the direction of travel. Cast further into
	# the same water once a bank is in reach, without crossing another shore.
	var best := Vector2.INF
	var best_score := INF
	for i in 24:
		var dir := Vector2.RIGHT.rotated(i * TAU / 24.0)
		for distance in range(40, int(REACH)+1, 15):
			var point := feet + dir * distance
			if _wet(point) < 0.9:
				continue
			var score := distance - 64.0 * dir.dot(facing)
			if score < best_score:
				best_score = score
				best = point
				for step in 10:
					point += dir * 18.0
					if _wet(point) < 0.9:
						break
					best = point
			break
	return best
