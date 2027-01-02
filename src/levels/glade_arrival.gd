extends "res://src/fx/arrival_rain.gd"
## First arrival only. The house and garden remain unchanged on later days.
const HANDS := preload("res://assets/levels/tree_home/door_hands.png")
const POND := Rect2(0, 3480, 1800, 36)
const POOL := Vector2(2160, 3510)


func _is_water(point: Vector2) -> bool:
	return POND.has_point(point) or ((point - POOL) / Vector2(340, 123)).length() < 1.0


func _spawn_ring(view: Rect2, p: Vector2) -> void:
	if view.has_point(POOL) and rng.randf() < 0.28:
		p = POOL + Vector2.from_angle(rng.randf() * TAU) * Vector2(300, 103) * sqrt(rng.randf())
	if _is_water(p) or _on_ground(p):
		rings.append(Vector3(p.x, p.y, 0))


func _windows() -> void:
	for center in [Vector2(1315,495),Vector2(1969,508)]:
		var lamp := Sprite2D.new()
		lamp.texture = FX.soft_tex()
		lamp.position = center
		lamp.scale = Vector2(495,540)/lamp.texture.get_size()
		var light := CanvasItemMaterial.new()
		light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		lamp.material = light
		lamp.modulate = Color(1,0.56,0.17,0.52)
		add_child(lamp)
		var flicker := lamp.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		flicker.tween_property(lamp,"modulate:a",0.76,1.35)
		flicker.tween_property(lamp,"modulate:a",0.52,1.8)


func _footfalls(runner: Actor) -> void:
	var last := runner.position
	var side := 1
	while is_instance_valid(runner) and runner.position.y > 1850:
		await get_tree().physics_frame
		if not is_instance_valid(runner): return
		if last.distance_to(runner.position) < 84: continue
		last = runner.position
		side = -side
		rings.append(Vector3(last.x+side*12,last.y,0))


func _reveal(lvl: Level) -> void:
	var cam := lvl.camera
	UI.hud_visible(false)
	Audio.hold_thunder()
	# The crown extends above the map. Continue the canopy behind it for this shot.
	var canopy := Sprite2D.new()
	canopy.texture = lvl.get_node("Ground/Bg0_0_0").texture
	canopy.region_enabled = true
	canopy.region_rect = Rect2(0,0,4096,48)
	canopy.centered = false
	canopy.flip_v = true
	canopy.scale.y = 19.0
	canopy.position.y = -912
	lvl.get_node("Ground").add_child(canopy)
	cam.limit_top = -900
	cam.follow = false
	cam.position_smoothing_enabled = false
	cam.position = Vector2(3010,3400)
	cam.zoom = Vector2.ONE*1.27
	cam.reset_smoothing()
	cam.reset_physics_interpolation()
	await Director.begin()
	await Director.wait(0.45)
	# Elara knows the bank. Keep her just ahead of Knate around the pond.
	var lead := lvl.buddy
	var friend := lvl.player
	lead.scripted = true
	var masks := [lead.collision_mask,friend.collision_mask]
	lead.collision_mask = 0
	friend.collision_mask = 0
	_footfalls(lead)
	_footfalls(friend)
	cam.pan_to(Vector2(2380,3290),2.05,1.05)
	await Director.walk_all([
		[lead,[Vector2(3380,3230),Vector2(2690,3110)]],
		[friend,[Vector2(3430,3320),Vector2(2810,3190)]]],530)
	Audio.crossroads_thunder()
	Director.flash(Color(0.72,0.83,1.0,0.23),0.39)
	cam.pan_to(Vector2(1470,2950),2.5,1.03)
	await Director.walk_all([
		[lead,[Vector2(1720,3080),Vector2(1250,2980)]],
		[friend,[Vector2(1850,3170),Vector2(1400,3075)]]],550)
	lead.face(friend)
	friend.face(lead)
	await Director.say(["elara/default: Knate! See those two lights through the trees?"])
	lead.face(Vector2.UP)
	friend.face(Vector2.UP)
	lead.collision_mask = masks[0]
	friend.collision_mask = masks[1]
	await Director.wait(0.38)
	var music := AudioStreamPlayer.new()
	add_child(music)
	music.bus = "Music"
	music.stream = preload("res://assets/audio/music/heartwood_extended.ogg")
	music.volume_db = -45
	music.play()
	var swell := music.create_tween()
	swell.tween_property(music,"volume_db",-9.0,2.0)
	swell.tween_interval(9.1)
	swell.tween_property(music,"volume_db",-55.0,3.2)
	swell.tween_callback(music.queue_free)
	Audio.crossroads_thunder()
	Director.flash(Color(0.72,0.83,1.0,0.38),0.58)
	await Director.pan(Vector2(1990,510),2.65,0.495)
	var titles := CanvasLayer.new()
	add_child(titles)
	titles.layer = 9
	var title := ThemeBuilder.label("Elara’s Glade",60,Color("fff2cf"),ThemeBuilder.serif,7)
	titles.add_child(title)
	title.set_anchors_preset(Control.PRESET_TOP_LEFT)
	title.position = get_viewport_rect().size*Vector2(0.70,0.69)
	var sub := ThemeBuilder.label("Day 1  ·  Somewhere Safe",31,Color("ffe0ab"),ThemeBuilder.serif,5)
	title.add_child(sub)
	sub.position = Vector2(5,80)
	title.modulate.a = 0
	var fade := title.create_tween()
	fade.tween_property(title,"modulate:a",1.0,0.7)
	fade.tween_interval(2.45)
	fade.tween_property(title,"modulate:a",0.0,0.65)
	await Director.pan(Vector2(2010,464),3.9,0.485)
	titles.queue_free()
	await Director.pan(Vector2(1480,2350),2.10,0.84)
	cam.limit_top = 0
	canopy.queue_free()
	await Director.pan(Vector2(1370,2930),1.24,1.23)
	lead.face(friend)
	friend.face(lead)
	await Director.say(["elara/happy: That's home.",
		"knate/default: I could see those windows all the way back at the bend.",
		"elara/default: My mother always left a light on for anyone caught out on the road."])
	await Director.wait(0.42)
	await Director.say(["knate/default: It works.",
		"elara/happy: Come on. Just a little farther."])
	Audio.crossroads_thunder()
	Director.flash(Color(0.74,0.85,1,0.27),0.42)
	cam.pan_to(Vector2(1290,2275),1.30,lvl.camera_zoom)
	await Director.walk_all([[lead,Vector2(1250,2345)],[friend,[Vector2(1355,2920),Vector2(1380,2420)]]],455)
	lead.scripted = false
	lead.reset_trail()
	await Director.end()
	UI.hud_visible(true)
	Game.set_flag("glade_revealed")


func enter_home(lvl: Level) -> void:
	name = "GladeDownpour"
	z_index = 500
	_windows()
	ground = [Rect2(500, 2960, 3000, 200), Rect2(2850, 3170, 1170, 560),
		Rect2(1100, 2000, 395, 850), Rect2(1530, 2020, 1700, 535),
		Rect2(887, 1960, 210, 414), Rect2(3050, 1300, 155, 600)]
	rain = 1.0
	Audio.start_downpour().bus = &"Ambience"
	var gate := lvl.marker("gate")
	var door := lvl.marker("door")
	if not Game.flag("glade_revealed") and lvl.player.position.x > 3400 and lvl.buddy:
		await _reveal(lvl)
	var through_gate := lvl.player.position.y < gate.y
	Game.set_objective(door if through_gate else gate,"Run to Elara’s front door" if through_gate else "Run through the garden gate")
	while is_inside_tree():
		await get_tree().physics_frame
		if not is_inside_tree(): return
		if Director.busy or Game.transitioning: continue
		var here := lvl.player.global_position
		if not through_gate and here.y < gate.y:
			through_gate = true
			Game.set_objective(door,"Run to Elara’s front door")
		if at_door(lvl): break
	Game.set_objective(null)
	if Game.flag("first_supper","") == "":
		Game.set_flag("first_supper","arrival")
	await walk_inside(lvl)


static func at_door(lvl: Level) -> bool:
	var here := lvl.player.position
	return absf(here.x-1650) < 145 and here.y < 2010 and here.y > 1800 and lvl.player.move_input.y < -0.2


func walk_inside(lvl: Level) -> void:
	await Director.begin(false)
	if Game.flag("first_supper","") == "arrival" and lvl.buddy:
		await _first_door(lvl)
		return
	await _open_door(lvl)
	var party := [[lvl.player,Vector2(1690,1795)]]
	if lvl.buddy: party.append([lvl.buddy,Vector2(1595,1830)])
	for move in party:
		move[0].collision_mask = 0
		move[0].z_index = 1
	await Director.walk_all(party,310)
	Game.goto_level("living_room","start",0.25)


var door_panel: Polygon2D
var door_light: Polygon2D
var door_glow: Sprite2D


const THRESHOLD := preload("res://assets/levels/tree_home/storm_threshold.png")
const FOOT_X := [160,160,170,167,174,168,162,159,161,176,160,165,174,170,172,168]
const FOOT_Y := [296,296,297,297,297,297,297,297,298,298,298,298,299,299,299,299]
var door_shape: PackedVector2Array
var rim: Polygon2D
var atlas_origin: Vector2
var atlas_step: Vector2
var knate_cel: Sprite2D
var elara_cel: Sprite2D


func _threshold_actor(actor: Actor) -> Sprite2D:
	var cel := Sprite2D.new()
	cel.texture = THRESHOLD
	cel.centered = false
	cel.region_enabled = true
	cel.region_filter_clip_enabled = true
	cel.scale = Vector2.ONE * (0.57 if actor.display_name == "Elara" else 0.555)
	actor.sprite.hide()
	actor.add_child(cel)
	return cel


func _frame(cel: Sprite2D, index: int) -> void:
	var corner := (Vector2(index % 4, index >> 2)*313.5).round()
	cel.region_rect = Rect2(corner,Vector2(313,313))
	cel.offset = -Vector2(FOOT_X[index],FOOT_Y[index])
	cel.set_meta("drawing",index)


func _swing(amount: float) -> void:
	# As the free edge recedes into the room, the sill and the light
	# on the wet doorstep follow it. Keep the hinge fixed at the jamb.
	var width := lerpf(0.12,1.0,amount)
	var depth := sqrt(maxf(0,1.0-width*width))
	door_panel.scale.x = width
	# Project the original painted arch into the room, clipping at the jamb.
	var rise := depth*53.0
	var face := PackedVector2Array()
	for p in door_shape:
		face.append(Vector2(p.x*width, p.y + rise*p.x/306.0))
	var clipped: PackedVector2Array = Geometry2D.intersect_polygons(door_shape,face)[0]
	var local := PackedVector2Array()
	var uv := PackedVector2Array()
	for p in clipped:
		var x := p.x/width
		local.append(Vector2(x,p.y))
		uv.append(atlas_origin + Vector2(x,p.y-rise*x/306.0)*atlas_step)
	door_panel.uv = uv
	door_panel.polygon = local
	door_panel.self_modulate = Color("908087").lerp(Color.WHITE,amount)
	# Give the exposed edge thickness, following the same arch as the face.
	var side := face.slice(0,6)
	var lip := Vector2(-12,3)*depth
	for i in range(5,-1,-1):
		side.append(face[i]+lip)
	rim.visible = depth > 0.02
	if rim.visible:
		var parts := Geometry2D.intersect_polygons(door_shape,side)
		rim.visible = not parts.is_empty()
		if rim.visible: rim.polygon = parts[0]
	rim.z_index = door_panel.z_index
	var edge := -304.0*width
	door_light.polygon = PackedVector2Array([Vector2(-304,-8),Vector2(edge,-8),
		Vector2(edge+98-247*amount,269),Vector2(-453,269)])
	door_light.modulate.a = 1.0-amount
	door_glow.position.x = lerpf(-154,-286,amount)
	door_glow.modulate.a = 0.23*(1.0-amount)


# Registration points in the hand atlas, measured from each cell's origin.
const BOOTS := [Vector2(171,288),Vector2(170,286),Vector2(168,287),Vector2(168,287),
	Vector2(167,288),Vector2(165,288),Vector2(164,288),Vector2(169,288),
	Vector2(160,293),Vector2(159,293),Vector2(160,293),Vector2(160,293),
	Vector2(159,293),Vector2(158,293),Vector2(160,293),Vector2(159,293)]
# Keep the original painted knob at arm height in both the static house
# and the moving door. Only the vertical grain around the pull is remapped.
static func fit_handle(house: Sprite2D) -> void:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform vec2 knob;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	vec2 d = (UV - knob) / TEXTURE_PIXEL_SIZE;
	float grain = 1.0 - smoothstep(22.0, 35.0, abs(d.x));
	float shift = smoothstep(-113.0, 40.0, d.y) * (1.0 - smoothstep(87.0, 118.0, d.y));
	COLOR = texture(TEXTURE, UV - vec2(0.0, 65.0 * grain * shift * TEXTURE_PIXEL_SIZE.y)) * tint;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var origin := house.to_local(Vector2(1545,1704)) - house.get_rect().position + house.region_rect.position
	mat.set_shader_parameter("knob",origin / house.texture.get_size())
	house.material = mat


func _hands(cel: Sprite2D, index: int) -> void:
	if cel.get_meta("drawing",-1) == 16+index: return
	cel.texture = HANDS
	cel.scale = Vector2.ONE * (0.63 if index < 8 else 0.57)
	var corner := (Vector2(index%4,index>>2)*313.5).round()
	cel.region_rect = Rect2(corner,Vector2(313,313))
	cel.offset = -BOOTS[index]
	cel.set_meta("drawing",16+index)


# Only the arm changes pose. Boots stay fixed until the normal walk cycle.
func _push(amount: float) -> void:
	_swing(amount)
	if not elara_cel: return
	var travel := 1.0-amount
	if travel < 0.012: _hands(elara_cel,3)
	elif travel < 0.046: _hands(elara_cel,4)
	elif travel < 0.22: _hands(elara_cel,6)
	elif travel < 0.42: _hands(elara_cel,1)
	else: _hands(elara_cel,7)


func _pull(amount: float) -> void:
	_swing(amount)
	Audio.door_closed_fraction(amount)
	if amount < 0.032: _hands(knate_cel,12)
	elif amount < 0.093: _hands(knate_cel,13)
	elif amount < 0.18: _hands(knate_cel,14)
	elif amount < 0.32: _hands(knate_cel,15)
	else: _hands(knate_cel,8)
	if amount>0.25 and elara_cel.get_meta("drawing")!=15: _frame(elara_cel,15)


func _close_behind_them(lvl: Level) -> void:
	knate_cel = _threshold_actor(lvl.player)
	elara_cel = _threshold_actor(lvl.buddy)
	_frame(elara_cel,12)
	# Look out at the rain, catch a breath, then take the edge in hand.
	lvl.camera.pan_to(Vector2(1650,1698),2.75,1.71)
	var timing := [0.12,0.11,0.12,0.17,0.47,0.17]
	for i in timing.size():
		_frame(knate_cel,i)
		if i == 1: _frame(elara_cel,13)
		if i == 3: _frame(elara_cel,14)
		await Director.wait(timing[i])
	for pose in [8,9,10,11]:
		_hands(knate_cel,pose)
		await Director.wait(0.11 if pose != 11 else 0.18)
	door_panel.z_index = 4
	Audio.begin_door_close()
	var close := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	close.tween_method(_pull,0.0,1.0,1.38)
	await close.finished
	Audio.sfx("thud",-10,0.0,0.84)
	await Director.wait(0.42)


func _first_door(lvl: Level) -> void:
	var ella := lvl.buddy
	var knate := lvl.player
	UI.hud_visible(false)
	ella.z_index = 1
	knate.z_index = 1
	ella.collision_mask = 0
	knate.collision_mask = 0
	ella.scripted = true
	lvl.camera.pan_to(Vector2(1640,1750),1.05,1.51)
	await Director.walk_all([[ella,Vector2(1494,1849)],[knate,Vector2(1805,1930)]],305)
	ella.face(Vector2.RIGHT)
	knate.face(ella)
	await Director.wait(0.22)
	elara_cel = _threshold_actor(ella)
	for pose in [0,1,2,3]:
		_hands(elara_cel,pose)
		await Director.wait(0.12 if pose != 3 else 0.19)
	await _open_door(lvl)
	await Director.wait(0.16)
	elara_cel.queue_free()
	elara_cel = null
	ella.sprite.show()
	ella.face(knate)
	lvl.camera.pan_to(Vector2(1650,1695),1.58,1.55)
	await Director.walk_all([[ella,Vector2(1594,1716)],[knate,Vector2(1710,1858)]],240)
	await knate.walk_to(Vector2(1709,1795),205)
	await _close_behind_them(lvl)
	Game.goto_level("living_room","start",0.32)


func _open_door(lvl: Level) -> void:
	# Sample the original door from the tree atlas. Its right jamb is the hinge.
	var house := lvl.world.get_node("Prop2") as Sprite2D
	var hinge := Vector2(1801, 1843)
	var outline := PackedVector2Array([
		Vector2(1495, 1835), Vector2(1516, 1627), Vector2(1527, 1588),
		Vector2(1549, 1556), Vector2(1584, 1532), Vector2(1621, 1521),
		Vector2(1672, 1521), Vector2(1716, 1533), Vector2(1748, 1556),
		Vector2(1769, 1594), Vector2(1780, 1640), Vector2(1801, 1835),
		Vector2(1730, 1842), Vector2(1630, 1845), Vector2(1550, 1842)])
	var inside := Polygon2D.new()
	var local := PackedVector2Array()
	var uv := PackedVector2Array()
	var room_uv := PackedVector2Array()
	var painting := preload("res://assets/levels/tree_home/living_room.png")
	for point in outline:
		local.append(point - hinge)
		uv.append(house.to_local(point) - house.get_rect().position + house.region_rect.position)
		# Frame the entry rug between the two planters, just behind the sill.
		var fraction := (point-Vector2(1495,1521))/Vector2(306,324)
		room_uv.append(Vector2(903,1335) + fraction*Vector2(261,408))
	inside.name = "OpenLivingRoom"
	inside.position = hinge
	inside.polygon = local
	inside.texture = painting
	inside.uv = room_uv
	inside.self_modulate = Color(1.13,1.02,0.93)
	inside.z_index = 0
	lvl.world.add_child(inside)
	var panel := Polygon2D.new()
	door_shape = local
	panel.polygon = local
	# Scale and vertex updates must land on the same frame.
	panel.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	atlas_origin = house.to_local(hinge) - house.get_rect().position + house.region_rect.position
	atlas_step = house.to_local(hinge+Vector2.ONE) - house.to_local(hinge)
	rim = Polygon2D.new()
	rim.color = Color("564033")
	inside.add_child(rim)
	panel.uv = uv
	panel.texture = house.texture
	panel.material = house.material
	inside.add_child(panel)
	var spill := Polygon2D.new()
	spill.polygon = PackedVector2Array([Vector2(-304, -8), Vector2(0, -8), Vector2(98, 269), Vector2(-453, 269)])
	spill.vertex_colors = PackedColorArray([Color(1, 0.7, 0.3, 0.5), Color(1, 0.7, 0.3, 0.5), Color.TRANSPARENT, Color.TRANSPARENT])
	spill.modulate.a = 0
	inside.add_child(spill)
	var warmth := Sprite2D.new()
	warmth.texture = FX.soft_tex()
	warmth.scale = Vector2(490,445)/warmth.texture.get_size()
	warmth.position = Vector2(-154,-95)
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	warmth.material = glow
	warmth.modulate = Color(1,0.57,0.22,0)
	inside.add_child(warmth)
	door_panel = panel
	door_light = spill
	door_glow = warmth
	_swing(1.0)
	Audio.sfx("gate_open", -5.0)
	var swing := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	swing.tween_method(_push,1.0,0.0,1.02 if elara_cel else 0.76)
	await swing.finished
