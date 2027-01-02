extends Node2D
## Origin is the carved seal on top of the stone.
var progress := 0.0
var impact := 0.0
var danger_side := 0
var age := 0.0
var power := 0.0
var _circles := preload("res://src/levels/ritual_circles.gd").new()
var _lamp := PointLight2D.new()
var _waves := ShaderMaterial.new()
var _halo := Sprite2D.new()


var _inlay := ShaderMaterial.new()
var _joints := ShaderMaterial.new()
var _paving := Node2D.new()
var _floor: Sprite2D
var _medallion := Sprite2D.new()
var _carving := ShaderMaterial.new()
var _spill := PointLight2D.new()
var _arrival := 0.0
var _lamps: Array[Torch] = []
var _halos: Array[Sprite2D] = []
var _delays := PackedFloat32Array()


func circles_lit() -> int:
	return clampi(int(progress * 4.0), 0, 4)


func bind_room(floor_art: Sprite2D, world: Node2D, tile: Sprite2D, center: Vector2) -> void:
	_floor = floor_art
	_inlay.shader = preload("res://shaders/ritual_inlay.gdshader")
	_floor.material = _inlay
	# The south edge of the stone ring continues onto the second background tile.
	_joints.shader = preload("res://shaders/ritual_paving.gdshader")
	_paving.name = "PavingLight"
	_paving.material = _joints
	_paving.z_index = floor_art.z_index
	_paving.hide()
	floor_art.get_parent().add_child(_paving)
	for base: Sprite2D in [tile.get_node("../Bg0_0_0"), tile]:
		var area := Rect2(160, 990, 3300, 2910).intersection(Rect2(base.position, base.get_rect().size))
		var overlay := Sprite2D.new()
		overlay.texture = base.texture
		overlay.region_enabled = true
		overlay.region_rect = Rect2(area.position - base.position, area.size)
		overlay.position = area.get_center()
		overlay.use_parent_material = true
		_paving.add_child(overlay)
	_circles.material = material
	_circles.z_index = floor_art.z_index
	floor_art.get_parent().add_child(_circles)
	# Reuse the painted floor so each groove lights up under Knate's feet.
	var patch := Rect2(center - tile.position - Vector2(480, 420), Vector2(960, 840))
	_medallion.name = "MedallionLight"
	_medallion.texture = tile.texture
	_medallion.region_enabled = true
	_medallion.region_rect = patch
	_medallion.position = center
	_medallion.z_index = 1
	_carving.shader = preload("res://shaders/ritual_medallion.gdshader")
	_carving.set_shader_parameter("center", patch.get_center())
	_medallion.material = _carving
	_medallion.hide()
	tile.get_parent().add_child(_medallion)
	_spill.texture = FX.soft_tex()
	_spill.texture_scale = 14.0
	_spill.color = Color("a279ff")
	_spill.energy = 0.0
	_medallion.add_child(_spill)
	_arrival = 0.22 + center.distance_to(floor_art.position) / 1060.0
	for lamp in world.get_children():
		if lamp is Torch:
			_lamps.append(lamp)
			var halo := Sprite2D.new()
			halo.texture = FX.soft_tex()
			halo.material = material
			lamp.add_child(halo)
			_halos.append(halo)
			_delays.append(0.22 + lamp.global_position.distance_to(_floor.global_position) / 1060.0)


func _light_room() -> void:
	_circles.update_spell(progress, power, age)
	_floor.visible = power > 0.001
	_paving.visible = _floor.visible and age > 1.0
	if _paving.visible:
		_joints.set_shader_parameter("age", age)
		_joints.set_shader_parameter("power", power)
		_joints.set_shader_parameter("pulse", Settings.flash_strength)
	_inlay.set_shader_parameter("age", age)
	_inlay.set_shader_parameter("power", power)
	var local_age := age - _arrival
	var strength := power * smoothstep(-0.22, 0.18, local_age)
	_medallion.visible = strength > 0.001
	if _medallion.visible:
		var beat := pow(maxf(0.0, cos(local_age * 2.65 - 0.48)), 6) * Settings.flash_strength
		_carving.set_shader_parameter("age", local_age)
		_carving.set_shader_parameter("power", strength)
		_carving.set_shader_parameter("pulse", beat)
		_spill.energy = strength * (0.36 + 0.34 * beat)
	for i in _lamps.size():
		var t := age - _delays[i]
		var surge := power * smoothstep(-0.22, 0.18, t)
		var flare := surge * pow(maxf(0.0, cos(t * 2.65 - 0.48)), 6)
		if progress > 0.5 and signf(_lamps[i].global_position.x - global_position.x) == danger_side:
			flare += 0.6 * power * (0.5 + sin(age*7.0)*0.5)
		flare *= Settings.flash_strength
		_lamps[i].energy = (0.85 + 0.48 * surge + 1.25 * flare) * (1.0 - impact * Settings.flash_strength * absf(sin(age * 34.0)))
		_halos[i].scale = Vector2.ONE * (1.65 + surge + 2.2 * flare)
		_halos[i].modulate = Color(0.55, 0.32 + 0.55 * flare, 1, 0.19 + 0.18 * surge + 0.41 * flare)


func _ready() -> void:
	var floor_wave := Sprite2D.new()
	floor_wave.texture = FX.soft_tex()
	floor_wave.scale = Vector2(3000, 2380) / 64
	floor_wave.position.y = 135
	_waves.shader = preload("res://shaders/ritual_waves.gdshader")
	floor_wave.material = _waves
	floor_wave.z_index = -3  # Above the cinematic floor, below the light shafts.
	add_child(floor_wave)
	_lamp.texture = FX.soft_tex()
	_lamp.texture_scale = 51.0
	_lamp.color = Color("b78aff")
	_lamp.energy = 0.0
	add_child(_lamp)
	_halo.texture = FX.soft_tex()
	_halo.scale = Vector2(6.2, 3.4)
	add_child(_halo)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = add
	_halo.use_parent_material = true
	z_index = 3


func _process(delta: float) -> void:
	impact = move_toward(impact,0.0,delta * 1.6)
	age += delta
	if _floor:
		_light_room()
	var pulse := 0.5 + 0.5 * sin(age * 3.5)
	_lamp.energy = power * (0.32 + 0.11 * pulse)
	_waves.set_shader_parameter("age", age)
	_waves.set_shader_parameter("intensity", power)
	_halo.modulate = Color(0.52, 0.27, 1.0, power * (0.62 + 0.27 * pulse))
	queue_redraw()


func _draw() -> void:
	if power < 0.01:
		return
	var pulse := 0.5 + 0.5 * sin(age * 3.5)
	# Loose fragments rise along the room perimeter. Keep the combat lanes clear.
	if progress > 0.35:
		var wind := smoothstep(0.35,0.95,progress)
		for i in 24:
			var t := fposmod(age * 0.46 + i * 0.618,1)
			var a := i*2.4 + t*wind
			var foot := Vector2(cos(a)*710,sin(a)*520)
			var point := foot*(1.0 - t*0.21) + Vector2.UP*180*t*wind
			draw_set_transform(point, a+t*5)
			var ink := Color(0.42,0.32,0.51,sin(PI*t)*wind*power)
			if i%5 == 0:
				draw_rect(Rect2(-8,-5,16,11),Color(1.0,0.85,0.63,ink.a))
				draw_line(Vector2(-5,0),Vector2(5,0),ink,1.5)
			else:
				draw_colored_polygon(PackedVector2Array([Vector2(-5,4),Vector2(-2,-6),Vector2(7,1)]),ink)
		draw_set_transform(Vector2.ZERO)
	# The centre stays open so Aldric and the book read clearly behind it.
	for i in 8:
		var a := TAU * i / 8.0 + age * 0.42
		var foot := Vector2(cos(a)*115, sin(a)*78)
		var height := 250 + 114 * sin(age * 1.6 + i * 5.1)
		var top := foot + Vector2(foot.x * 0.76, -height)
		var alpha := power * (0.25 + 0.09 * pulse) * smoothstep(0.0, 95.0, absf(top.x))
		draw_polygon(PackedVector2Array([foot-Vector2(6,0),foot+Vector2(6,0),top+Vector2(22,0),top-Vector2(22,0)]),
			PackedColorArray([Color(0.55,0.85,1,alpha),Color(0.55,0.85,1,alpha),Color(0.55,0.85,1,0),Color(0.55,0.85,1,0)]))
	for i in 56:
		var t := fposmod(age * (0.23 + 0.03 * (i % 6)) + i * 0.618, 1.0)
		var a := i * 2.4 + age * 0.7
		var point := Vector2(cos(a) * (95 + 165 * t), sin(a) * 56 - t * 440)
		var light := Color(0.76,0.9,1,power * sin(PI*t))
		draw_line(point, point + Vector2(0, 3 + i%8), light, 1.7, true)
		if i % 4 == 0:
			draw_line(point-Vector2(3,0), point+Vector2(3,0), light, 1.4, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1,0.69))
	for i in 4:
		var start := age * 0.6 + i * PI/2
		draw_arc(Vector2.ZERO, 117, start, start+1.24, 26, Color(0.72,0.89,1,power), 3, true)
	draw_circle(Vector2.ZERO, 45 + pulse * 4, Color(0.63,0.36,1,0.5 * power))
	draw_set_transform(Vector2.ZERO)
