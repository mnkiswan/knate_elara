extends Node2D
## One depth grid drives the surface shader, fish ranges and bank interaction.
const DATA := preload("res://data/water_cells.gd")
const PADDIES := preload("res://data/paddy_fields.gd")
const CELL := 10.0
const REACH := 175.0
var _banks := PackedVector2Array()
var _brook: AudioStreamPlayer2D
var _frog: AudioStreamPlayer2D
var _next_call := 5.4
var _scan := 0.0
var _nearest := Vector2.INF
var _rng := RandomNumberGenerator.new()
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
			if lvl.level_id == "forest_farm" and PADDIES.intersects(area):
				continue
			_swimmer("fish", area, snow)
			if not lvl.arrival_wind() and ducks < 3 and area.get_area() > 24000 and lvl.level_id in ["forest_bridge", "forest_lake", "forest_south", "home"]:
				_swimmer("duck", area, snow)
				ducks += 1
			if area.get_area() > 42000:
				_swimmer("fish", area, snow)
		if lvl.player and not lvl.arrival_wind():
			spot = FishingSpot.new()
			spot.roaming = true
			spot.name = "BankFishing"
			add_child(spot)
			process_physics_priority = -1
	if lvl.level_id == "falls":
		_spray()
		_whispering_falls_audio()
	if lvl.level_id in ["forest_crossroads", "forest_east", "forest_bend"]:
		for prop in lvl.world.get_children():
			if prop is Sprite2D and prop.region_rect.size == Vector2(723, 474):
				for x in [-215, 75]:
					var basin := Rect2(prop.global_position + Vector2(x, -63), Vector2(140, 90))
					_banks.append(basin.get_center())
					var fish := Critter.new()
					fish.kind = "fish"
					fish.area = basin
					fish.position = prop.to_local(basin.get_center())
					prop.add_child(fish)
					fish.z_index = 0
	# Cache shoreline samples once. Frozen water has no frog chorus.
	if depth and not snow:
		for y in range(0, depth.get_height(), 7):
			for x in range(0, depth.get_width(), 7):
				if depth.get_pixel(x,y).r <= 0.0:
					continue
				var point := Vector2(x,y) * CELL
				for offset in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
					if _wet(point + offset * 80.0) == 0.0:
						_banks.append(point)
						break
	if not _banks.is_empty():
		_frog = _sound("BankFrog", preload("res://assets/audio/sfx/frog_croak.wav"), 1240, -5)
		if lvl.level_id != "falls" and lvl.arrival_wind() and depth:
			# The normal brook recording includes birdsong. Keep storm water isolated.
			_brook = _sound("Flow", preload("res://assets/audio/sfx/forest_cascade.ogg"), 980, -14)
			_brook.pitch_scale = 0.82
	set_process(_frog != null)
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
		if grid:
			m.set_shader_parameter("depth_map", grid)
			m.set_shader_parameter("water_extent", Vector2(depth.get_size()) * CELL)
		s.material = m
		Foliage.bind_painted_crowns(s)


func _whispering_falls_audio() -> void:
	# Anchor the two channels on opposite sides of the bridge. Fixed sources
	# keep their stereo positions when the closest bank changes underfoot.
	var river := preload("res://assets/audio/sfx/whispering_current.ogg")
	var pool := preload("res://assets/audio/sfx/falls_pool.ogg")
	_water_loop("Cascade", preload("res://assets/audio/sfx/forest_cascade.ogg"), Vector2(2390,442), 1940, -11, 1.0, 0.0)
	_water_loop("PlungePool", pool, Vector2(2420,532), 990, -4, 1.0, 0.0)
	_water_loop("BridgeWest", river, Vector2(2220,1660), 930, -6, 0.93, 0.0)
	_water_loop("BridgeEast", river, Vector2(2650,1760), 930, -6, 1.07, 6.2)
	_water_loop("LowerStream", river, Vector2(1480,2570), 1040, -4, 1.0, 10.3)
	_water_loop("PondShore", river, Vector2(1450,3480), 810, -12, 0.78, 3.5)


func _water_loop(label: String, stream: AudioStreamOggVorbis, point: Vector2, radius: float, gain: float, pitch: float, offset: float) -> void:
	var source := _sound(label, stream, radius, gain)
	source.position = point
	source.pitch_scale = pitch
	source.play(offset)


func _sound(label: String, stream: AudioStream, radius: float, gain: float) -> AudioStreamPlayer2D:
	var emitter := AudioStreamPlayer2D.new()
	emitter.name = label
	emitter.bus = "Ambience"
	emitter.stream = stream
	emitter.max_distance = radius
	emitter.volume_db = gain
	emitter.panning_strength = 0.65
	add_child(emitter)
	return emitter


func _process(delta: float) -> void:
	if not is_instance_valid(level.player):
		return
	_scan -= delta
	_next_call -= delta
	if _scan <= 0.0:
		_scan = 0.2
		var here := level.player.global_position
		var distance := INF
		for point in _banks:
			var d := here.distance_squared_to(point)
			if d < distance:
				distance = d
				_nearest = point
		if _brook and not _brook.playing and distance < 980.0 * 980.0:
			_brook.position = _nearest
			_brook.play()
		if _next_call <= 0 and distance < 780.0 * 780.0 and not Director.busy and Audio.gust_strength < 0.5:
			_frog.position = _nearest
			_frog.pitch_scale = _rng.randf_range(0.76, 1.08)
			_frog.play()
			_next_call = _rng.randf_range(6.5, 14.0)
	if _brook and _brook.playing:
		_brook.position = _brook.position.lerp(_nearest, 1.0 - exp(-4.0 * delta))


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
	# While planting, keep the same interact button for the row and farmer.
	if level.level_id == "forest_farm" and Life.day() == 2 and Life.pending():
		spot.offer(Vector2.INF)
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
