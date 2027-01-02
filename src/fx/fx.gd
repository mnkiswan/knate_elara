class_name FX
extends RefCounted
## Procedural visual effects. All textures are generated at runtime so effects
## stay crisp at any resolution and need no extra art.

static var _soft: Texture2D
static var _spark: Texture2D
static var _ring: Texture2D
static var _leaf: Texture2D
static var _noise: Texture2D
static var _font: Font


static func soft_tex() -> Texture2D:
	if _soft == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.5, 0.0)
		t.width = 64
		t.height = 64
		_soft = t
	return _soft


static func spark_tex() -> Texture2D:
	if _spark == null:
		var img := Image.create(32, 8, false, Image.FORMAT_RGBA8)
		for x in 32:
			for y in 8:
				var dx := absf(x - 15.5) / 16.0
				var dy := absf(y - 3.5) / 4.0
				var a := clampf(1.0 - (dx * dx + dy * dy * 1.0), 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a * a))
		_spark = ImageTexture.create_from_image(img)
	return _spark


static func ring_tex() -> Texture2D:
	if _ring == null:
		var n := 128
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for x in n:
			for y in n:
				var d := Vector2(x - n / 2.0 + 0.5, y - n / 2.0 + 0.5).length() / (n / 2.0)
				var a := clampf(1.0 - absf(d - 0.88) / 0.1, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_ring = ImageTexture.create_from_image(img)
	return _ring


static func leaf_tex() -> Texture2D:
	if _leaf == null:
		var img := Image.create(16, 10, false, Image.FORMAT_RGBA8)
		for x in 16:
			for y in 10:
				var dx := (x - 7.5) / 8.0
				var dy := (y - 4.5) / 5.0
				var a := 1.0 if dx * dx + dy * dy < 1.0 else 0.0
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_leaf = ImageTexture.create_from_image(img)
	return _leaf


static func noise_tex() -> Texture2D:
	if _noise == null:
		var n := FastNoiseLite.new()
		n.frequency = 0.06
		n.fractal_octaves = 3
		var t := NoiseTexture2D.new()
		t.noise = n
		t.width = 256
		t.height = 256
		t.seamless = true
		_noise = t
	return _noise


static func ui_font() -> Font:
	if _font == null:
		_font = load("res://assets/fonts/Poppins-Bold.ttf")
	return _font


static func _parent() -> Node:
	var l: Node = Game.level
	if l and is_instance_valid(l) and l.has_method("fx_parent"):
		return l.fx_parent()
	return l if l else Engine.get_main_loop().current_scene


static func _burst(pos: Vector2, amount: int, color: Color, speed: Vector2, life: float,
		scale_range: Vector2, tex: Texture2D, spread := 180.0, gravity := Vector2.ZERO,
		dir := Vector2.UP, align := false, z := 60) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = tex
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = life
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.gravity = gravity
	p.damping_min = speed.y * 0.9
	p.damping_max = speed.y * 1.6
	p.scale_amount_min = scale_range.x
	p.scale_amount_max = scale_range.y
	p.particle_flag_align_y = align
	var g := Gradient.new()
	g.set_color(0, color)
	g.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = g
	p.z_index = z
	p.global_position = pos
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	_parent().add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p


static func hit_spark(pos: Vector2, color := Color(1.0, 0.92, 0.7), big := false) -> void:
	_burst(pos, 14 if big else 9, color, Vector2(380, 900), 0.28, Vector2(0.8, 1.6), spark_tex(), 180.0, Vector2.ZERO, Vector2.UP, true)
	_burst(pos, 1, Color(color.r, color.g, color.b, 0.9), Vector2(0, 0), 0.16, Vector2(2.6, 3.4) if big else Vector2(1.6, 2.2), soft_tex())


static func dust(pos: Vector2, color := Color(0.85, 0.8, 0.7, 0.55), amount := 6) -> void:
	var p := _burst(pos, amount, color, Vector2(40, 140), 0.5, Vector2(0.5, 1.1), soft_tex(), 70.0, Vector2(0, -40), Vector2.UP, false, 0)
	p.material = null


static func smoke(pos: Vector2, color := Color(0.55, 0.25, 0.95, 0.9), amount := 26, big := 1.0) -> void:
	_burst(pos + Vector2(0, -40), amount, color, Vector2(60 * big, 260 * big), 0.9, Vector2(1.2 * big, 2.8 * big), soft_tex(), 180.0, Vector2(0, -120))
	_burst(pos + Vector2(0, -40), int(amount * 0.6), Color(0.9, 0.7, 1.0), Vector2(200, 600), 0.45, Vector2(0.6, 1.2), spark_tex(), 180.0, Vector2.ZERO, Vector2.UP, true)


static func soul(pos: Vector2, color := Color(0.6, 0.9, 1.0, 0.8)) -> void:
	_burst(pos, 10, color, Vector2(40, 120), 1.2, Vector2(0.3, 0.8), soft_tex(), 40.0, Vector2(0, -160))


## Tapered blade trail, aligned with the actual attack on its active frame.
static func blade_arc(pos: Vector2, heading: Vector2, reach: float, heavy: bool, reverse: bool) -> void:
	var arc := Node2D.new()
	arc.name = "BladeArc"
	arc.z_index = 56
	_parent().add_child(arc)
	arc.global_position = pos
	var turn := -1.0 if reverse else 1.0
	arc.rotation = heading.angle() - turn * 0.15
	var spread := 1.10 if heavy else 0.91
	var edge := PackedVector2Array()
	var inner := PackedVector2Array()
	var rim := PackedVector2Array()
	var rim_inner := PackedVector2Array()
	for i in range(25):
		var u := i / 24.0
		var angle := lerpf(-spread, spread, u) * turn
		var width := pow(maxf(0.0, sin(u * PI)), 0.75) * (37.0 if heavy else 25.0)
		var radial := Vector2.from_angle(angle)
		var radius := reach * (0.72 + 0.28 * sin(u * PI * 0.8))
		edge.append(radial * radius)
		rim.append(radial * (radius - 1.5))
		if i > 0 and i < 24:
			inner.append(radial * (radius - width))
			rim_inner.append(radial * (radius - width * 0.25 - 1.5))
	inner.reverse()
	edge.append_array(inner)
	rim_inner.reverse()
	rim.append_array(rim_inner)
	var band := Polygon2D.new()
	band.polygon = edge
	band.color = Color(1.0, 0.66, 0.26, 0.68)
	band.antialiased = true
	arc.add_child(band)
	var shine := Polygon2D.new()
	shine.polygon = rim
	shine.color = Color(1.0, 0.96, 0.77, 0.95)
	shine.antialiased = true
	arc.add_child(shine)
	var t := arc.create_tween().set_parallel()
	t.tween_property(arc, "rotation", arc.rotation + turn * 0.37, 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(arc, "modulate:a", 0.0, 0.16).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(arc.queue_free)


static func ring(pos: Vector2, radius: float, color := Color(0.8, 0.5, 1.0, 0.9), time := 0.45, width_scale := 1.0) -> void:
	var s := Sprite2D.new()
	s.texture = ring_tex()
	s.modulate = color
	s.z_index = 55
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = mat
	_parent().add_child(s)
	s.global_position = pos
	s.scale = Vector2.ONE * 0.1
	var target := Vector2.ONE * (radius * 2.0 / 128.0) * Vector2(1.0, 0.55 * width_scale)
	var t := s.create_tween().set_parallel()
	t.tween_property(s, "scale", target, time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(s, "modulate:a", 0.0, time).set_delay(time * 0.3)
	t.chain().tween_callback(s.queue_free)


static func telegraph(pos: Vector2, radius: float, time: float, color := Color(1.0, 0.25, 0.2, 0.6)) -> Node2D:
	var s := Sprite2D.new()
	s.texture = soft_tex()
	s.modulate = Color(color.r, color.g, color.b, 0.0)
	s.z_index = -5
	_parent().add_child(s)
	s.global_position = pos
	s.scale = Vector2(radius * 2.0 / 64.0, radius * 1.1 / 64.0)
	var r := Sprite2D.new()
	r.texture = ring_tex()
	r.modulate = color
	r.scale = Vector2(64.0 / 128.0, 64.0 / 128.0) * 1.0
	s.add_child(r)
	var t := s.create_tween()
	t.tween_property(s, "modulate:a", color.a, time * 0.6)
	t.tween_property(s, "modulate:a", color.a * 0.4, time * 0.2)
	t.tween_property(s, "modulate:a", color.a, time * 0.2)
	t.tween_callback(s.queue_free)
	return s


static func damage_number(pos: Vector2, value: int, color := Color(1, 1, 1), big := false) -> void:
	if Audio.nature_only:
		return
	var l := Label.new()
	l.text = str(value)
	l.add_theme_font_override("font", ui_font())
	l.add_theme_font_size_override("font_size", 46 if big else 34)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.02, 0.1))
	l.add_theme_constant_override("outline_size", 10)
	l.z_index = 90
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(120, 60)
	l.pivot_offset = Vector2(60, 30)
	_parent().add_child(l)
	l.global_position = pos - Vector2(60, 30) + Vector2(randf_range(-18, 18), 0)
	l.scale = Vector2(0.4, 0.4)
	var t := l.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(l, "scale", Vector2(1.15, 1.15) if big else Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(l, "position:y", l.position.y - 70, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "modulate:a", 0.0, 0.25)
	t.tween_callback(l.queue_free)


static func ghost(sprite: AnimatedSprite2D, color := Color(0.65, 0.5, 1.0, 0.55), life := 0.3) -> void:
	if sprite.sprite_frames == null:
		return
	var tex := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var g := Sprite2D.new()
	# A snapshot never moves. Interpolating its first frame from the FX
	# layer's origin would draw a distant copy of the actor for one frame.
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	g.texture = tex
	g.centered = sprite.centered
	g.offset = sprite.offset
	g.flip_h = sprite.flip_h
	g.modulate = color
	g.z_index = -1
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	g.material = mat
	_parent().add_child(g)
	g.global_transform = sprite.global_transform
	var t := g.create_tween()
	t.tween_property(g, "modulate:a", 0.0, life)
	t.tween_callback(g.queue_free)


static func emote(target: Node2D, symbol := "!", height := 190.0, color := Color(1, 0.85, 0.3)) -> void:
	var l := Label.new()
	l.text = symbol
	l.add_theme_font_override("font", ui_font())
	l.add_theme_font_size_override("font_size", 64)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.03, 0.12))
	l.add_theme_constant_override("outline_size", 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(80, 80)
	l.pivot_offset = Vector2(40, 70)
	l.position = Vector2(-40, -height - 70)
	l.z_index = 95
	l.z_as_relative = false
	target.add_child(l)
	l.scale = Vector2(0.2, 0.2)
	var t := l.create_tween()
	t.tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.9)
	t.tween_property(l, "modulate:a", 0.0, 0.3)
	t.tween_callback(l.queue_free)


## Long-lived ambient particles that follow the camera view.
static func ambient(kind: String, parent: Node) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = soft_tex()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(1300, 800)
	p.z_index = 70
	p.local_coords = false
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	match kind:
		"fireflies":
			p.amount = 46
			p.lifetime = 7.0
			p.gravity = Vector2(0, -4)
			p.initial_velocity_min = 4
			p.initial_velocity_max = 22
			p.spread = 180
			p.scale_amount_min = 0.12
			p.scale_amount_max = 0.3
			p.color = Color(0.85, 1.0, 0.55, 0.9)
			p.material = mat
			p.color_ramp = _fade_ramp(Color(0.85, 1.0, 0.5, 0.95))
		"motes":
			p.amount = 34
			p.lifetime = 9.0
			p.gravity = Vector2(6, -6)
			p.initial_velocity_min = 2
			p.initial_velocity_max = 10
			p.spread = 180
			p.scale_amount_min = 0.06
			p.scale_amount_max = 0.16
			p.material = mat
			p.color_ramp = _fade_ramp(Color(1.0, 0.95, 0.75, 0.55))
		"leaves":
			p.texture = leaf_tex()
			p.amount = 22
			p.lifetime = 9.0
			p.gravity = Vector2(18, 36)
			p.initial_velocity_min = 10
			p.initial_velocity_max = 40
			p.angular_velocity_min = -90
			p.angular_velocity_max = 90
			p.spread = 60
			p.direction = Vector2(1, 0.3)
			p.scale_amount_min = 0.7
			p.scale_amount_max = 1.4
			p.color_ramp = _fade_ramp(Color(0.62, 0.86, 0.36, 0.95))
		"embers":
			p.amount = 40
			p.lifetime = 4.0
			p.gravity = Vector2(0, -40)
			p.initial_velocity_min = 10
			p.initial_velocity_max = 50
			p.spread = 50
			p.direction = Vector2.UP
			p.scale_amount_min = 0.06
			p.scale_amount_max = 0.16
			p.material = mat
			p.color_ramp = _fade_ramp(Color(1.0, 0.55, 0.25, 0.95))
		"spirits":
			p.amount = 28
			p.lifetime = 6.0
			p.gravity = Vector2(0, -18)
			p.initial_velocity_min = 4
			p.initial_velocity_max = 18
			p.spread = 180
			p.scale_amount_min = 0.1
			p.scale_amount_max = 0.3
			p.material = mat
			p.color_ramp = _fade_ramp(Color(0.7, 0.45, 1.0, 0.8))
		"snow":
			p.amount = 90
			p.lifetime = 8.0
			p.gravity = Vector2(10, 45)
			p.initial_velocity_min = 10
			p.initial_velocity_max = 35
			p.spread = 40
			p.direction = Vector2(0.3, 1)
			p.scale_amount_min = 0.12
			p.scale_amount_max = 0.32
			p.color_ramp = _fade_ramp(Color(1.0, 1.0, 1.0, 1.0))
		"petals":
			p.texture = leaf_tex()
			p.amount = 20
			p.lifetime = 9.0
			p.gravity = Vector2(16, 30)
			p.initial_velocity_min = 10
			p.initial_velocity_max = 36
			p.angular_velocity_min = -120
			p.angular_velocity_max = 120
			p.spread = 60
			p.direction = Vector2(1, 0.3)
			p.scale_amount_min = 0.5
			p.scale_amount_max = 1.0
			p.color_ramp = _fade_ramp(Color(1.0, 0.72, 0.85, 0.95))
	parent.add_child(p)
	p.preprocess = p.lifetime
	p.emitting = true
	return p


static func _fade_ramp(c: Color) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.75, 1.0])
	g.colors = PackedColorArray([Color(c.r, c.g, c.b, 0.0), c, c, Color(c.r, c.g, c.b, 0.0)])
	return g
