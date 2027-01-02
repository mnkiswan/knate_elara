extends Node2D
## The three offerings brighten their respective arches and petals on the plaza.
const TINT := [Color("71dfff"), Color("ffca65"), Color("a1f982")]
const PETAL := [Vector2(2150, 1472), Vector2(2038, 1580), Vector2(2262, 1580)]
var lamps: Array[Vector2] = []
var crowns: Array[Vector2] = []
var guardians: Array[Node] = []
var strength := [0.0, 0.0, 0.0]
var clock := 0.0

func _ready() -> void:
	var court := Node2D.new()
	court.name = "PilgrimCourt"
	court.z_index = -9
	get_parent().call_deferred("add_child", court)
	court.draw.connect(_draw_court.bind(court))
	var world := get_node("../World")
	get_node("../CedarGlade").material.set_shader_parameter("gale", 1.0 if get_parent().arrival_wind() else 0.0)
	for child in world.get_children():
		if child.name.begins_with("PrayerLamp"):
			lamps.append(child.position + Vector2(0, -116))
		elif child.name.begins_with("Votive"):
			lamps.append(child.position + Vector2.UP * 42)
	var hall := world.get_node("AncestralHall") as Sprite2D
	for crest_x in [383, 768, 1153]:
		crowns.append(hall.position + Vector2(crest_x - 768, -296) * hall.scale)
		guardians.append(null)
	call_deferred("_find_guardians")
	_install()

func _find_guardians() -> void:
	for spirit in get_tree().get_nodes_in_group("river_guardians"):
		if get_parent().is_ancestor_of(spirit):
			var index := ["statue_water", "statue_land", "statue_forest"].find(spirit.key)
			if index >= 0:
				guardians[index] = spirit

func _process(delta: float) -> void:
	_courtyard(delta)
	clock = fmod(clock + delta, TAU * 100.0)
	for i in 3:
		var spirit = guardians[i]
		var target := 0.0
		if is_instance_valid(spirit) and spirit.awake:
			target = 1.0 + sin(spirit.pulse * PI)
		strength[i] = move_toward(strength[i], target, delta * 1.6)
	queue_redraw()

func _glow(at: Vector2, radius: float, tint: Color, opacity: float) -> void:
	draw_texture_rect(FX.soft_tex(), Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2), false, Color(tint, opacity))

# The ripple follows the bamboo spout on the basin sprite.
func _draw_basin() -> void:
	var basin := get_node("../World/PurificationBasin") as Sprite2D
	var hit := basin.position + Vector2(6, -80)
	draw_set_transform(hit, 0, Vector2(1, 0.29))
	for i in 2:
		var t := fposmod(clock * 1.45 + i * 0.5, 1.0)
		draw_arc(Vector2.ZERO, 2 + (22 + 42 * washed) * t, 0, TAU, 36, Color(0.63, 0.9, 1.0, 0.82 * (1.0-t)), 1.8, true)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	for i in 3:
		var t := fposmod(clock * 2.5 + i / 3.0, 1.0)
		var pos := hit + Vector2(2 * pow(1.0-t, 2), -34 * (1.0-t))
		draw_circle(pos, 1.35, Color(0.78, 0.95, 1.0, sin(PI*t)))


func _draw() -> void:
	_draw_basin()
	_garden()
	for p in lamps:
		var flame := sin(clock * 5.0 + p.x) * 0.05 + sin(clock * 8.0 + p.y) * 0.03
		_glow(p, 88, Color("ffac43"), (0.32 + flame) * _lamp(p))
		_glow(p, 26, Color("fff1a2"), (0.59 + flame) * _lamp(p))
	for i in 3:
		var p := crowns[i]
		var light: float = strength[i]
		var breath := sin(clock * 1.5 + i * 2.0)
		_glow(p, 100 + 28 * light, TINT[i], (0.35 + 0.06 * breath + light * 0.2) * welcome)
		_glow(p + Vector2(0, 184), 144, TINT[i], 0.12 + light * 0.07)
		if get_node("../World/Unity").visible:
			_glow(PETAL[i], 94, TINT[i], light * 0.28)
		for j in 13:
			var t := fmod(clock * 0.10 + j * 0.618 + i * 0.31, 1.0)
			var pos := Vector2(p.x + 116 * sin(j * 47.0 + i) + 16 * sin(clock + j), 1060 - t * 525)
			var alpha := sin(PI * t) * (0.65 + 0.32 * sin(clock * 2.0 + j))
			_glow(pos, 11, TINT[i], alpha * 0.57)
			draw_circle(pos, 2.4 + light, Color(TINT[i].lightened(0.6), alpha))

# Static shadows and fallen petals are drawn once, below the walkable mosaic.
func _draw_court(court: Node2D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 32471
	var center := Vector2(2150, 1550)
	# Project the lintel shadow between the two feet of each gate.
	for side in ["West", "East"]:
		var near_post: Vector2 = get_node("../Walls/" + side + "NearPost").position
		var far_post: Vector2 = get_node("../Walls/" + side + "FarPost").position
		for foot in [near_post, far_post]:
			court.draw_texture_rect(FX.soft_tex(), Rect2(foot - Vector2(74, 31), Vector2(148, 62)), false, Color(0.05, 0.09, 0.10, 0.62))
		court.draw_set_transform((near_post + far_post) * 0.5, (far_post - near_post).angle(), Vector2.ONE)
		court.draw_texture_rect(FX.soft_tex(), Rect2(-240, -37, 480, 74), false, Color(0.03,0.08,0.1,0.33))
		court.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# Feathered contact shadows bind the stonework to the grass.
	for child in get_node("../World").get_children():
		if not child is Sprite2D or child.z_index <= -7:
			continue
		var width: float = child.region_rect.size.x * child.scale.x
		if width < 80 or child.name.begins_with("statue_") or child.name.ends_with("Torii") or child.name.ends_with("RearPillar"):
			continue
		var size := Vector2(width * 1.28, minf(95, width * 0.51))
		court.draw_texture_rect(FX.soft_tex(), Rect2(child.position - size * Vector2(0.5,0.65), size), false, Color(0.04, 0.12, 0.10, 0.34))
	if not get_node("../World/Unity").visible:
		return
	for i in 110:
		var angle := rng.randf_range(0,TAU)
		var at := center + Vector2.from_angle(angle) * Vector2(1,0.69) * rng.randf_range(386,566)
		var axis := Vector2.from_angle(angle * 5) * rng.randf_range(3,6)
		var edge := axis.orthogonal() * 0.5
		court.draw_colored_polygon(PackedVector2Array([at-axis, at+edge, at+axis, at-edge]), [Color("ffd5c5"),Color("ec99aa"),Color("ffe28c")][i%3])

const PAIR := preload("res://assets/levels/forest_bank/prayer_pair.png")
const WISHES := [
	["narrator: A little boat is scratched into the wood. Beneath it, in a child's hand…", "narrator: Please let Papa hear the bell in the fog. I'll keep ringing it."],
	["narrator: Someone has tied two plaques together.", "narrator: Let the beans take root this year.", "narrator: In fresher ink, the second one reads, ‘They did. Thank you.’"]
]
var welcome := 0.0
var unveiling := false
var washed := 0.0
var next_bell := 12.0
var seal := 0.0
var seal_at := Vector2.ZERO
var floor_light: Node2D
var poses: Array[Sprite2D] = []
var sheltered := false
var entered_from_east := false
var eye := 0.0

func _install() -> void:
	floor_light = Node2D.new()
	floor_light.z_index = -2
	floor_light.draw.connect(_draw_floor)
	add_child(floor_light)
	floor_light.z_as_relative = false
	welcome = 1.0 if Game.flag("river_welcome") else 0.0
	for i in 3:
		var obj := get_node("../World/" + ("PurificationBasin" if i == 2 else "PrayerPlaques%d" % i)) as Sprite2D
		var prompt := Interactable.new()
		prompt.prompt = "Wash hands" if i == 2 else "Read wishes"
		prompt.radius = 158
		prompt.highlight = false
		prompt.position = obj.position
		prompt.interacted.connect(_visit.bind(i))
		add_child(prompt)

func _visit(_actor: Node, index: int) -> void:
	if Director.busy:
		return
	var lvl := get_parent() as Level
	await Director.begin()
	if index < 2:
		lvl.player.face(get_node("../World/PrayerPlaques%d" % index))
		await Director.say(WISHES[index])
	else:
		lvl.player.face(get_node("../World/PurificationBasin"))
		washed = 1.0
		Audio.sfx("splash", -12.0)
		await Director.wait(0.8)
		if lvl.buddy and not Game.flag("river_washed"):
			await Director.say(["elara/default: Here. Hold your hands under the bamboo.", "knate/thinking: It's warm.", "elara/thinking: It was cold when I came yesterday."])
			Game.set_flag("river_washed")
		else:
			await Director.say(["narrator: The water runs warm over your fingers."])
	await Director.end()

func _courtyard(delta: float) -> void:
	var lvl := get_parent() as Level
	if not is_instance_valid(lvl.player) or Game.level != lvl or Game.transitioning:
		return
	var x: float = lvl.player.position.x
	var inside := x > 625 and x < 3460
	if lvl.arrival_wind() and sheltered != inside:
		sheltered = inside
		Audio.forest_weather(true, inside)
		Audio.play_ambience("arrival_gale", -16.0 if inside else -2.0)
	var wind := lvl.get_node_or_null("ArrivalWind")
	if wind:
		wind.strength = move_toward(wind.strength, 0.27 if sheltered else 1.0, delta * 0.55)
	washed = maxf(0.0, washed - delta * 0.42)
	floor_light.queue_redraw()
	if Director.busy or unveiling or not lvl.player.controls_enabled:
		return
	if inside and (x < 860 or x > 3220) and lvl.buddy and not Game.flag("river_welcome") and not Game.flag("abducted"):
		entered_from_east = x > 2048
		_welcome()
	elif absf(x - 2140) < 720 and lvl.player.position.y < 1550:
		next_bell -= delta
		if next_bell <= 0:
			Audio.sfx("chime", -23.0, 0.08, 1.25)
			next_bell = 16.0

func _welcome() -> void:
	unveiling = true
	var old_zoom: float = Game.camera.zoom.x
	await Director.begin()
	Audio.sfx("chime", -14.0, 0.0, 0.85)
	create_tween().tween_property(self, "welcome", 1.0, 2.3)
	await Director.pan(Vector2(2140, 1020), 2.3, 0.96)
	await Director.say(["elara/thinking: Strange… They've never welcomed anyone like this before."])
	await Director.pan(Vector2(1850, 830), 1.05, 1.68)
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(self, "eye", 1.0, 0.34)
	t.tween_interval(0.75)
	t.tween_property(self, "eye", 0.0, 0.52)
	Audio.sfx("splash", -18.0)
	await t.finished
	await Director.say(["knate/thinking: Grandpa used to tap my hand twice before we said a prayer.", "knate/worried: I just felt it. Twice."])
	await Director.zoom(old_zoom, 0.58)
	Game.set_flag("river_welcome")
	await Director.end()
	unveiling = false

func kneel(at: Vector2) -> void:
	var lvl := get_parent() as Level
	var pairs := []
	for hero in [lvl.player, lvl.buddy]:
		if not is_instance_valid(hero):
			continue
		hero.scripted = true
		var side: int = -1 if hero.display_name == "Knate" else 1
		pairs.append([hero, at + Vector2(side * 68, 152)])
	await Director.walk_all(pairs, 245.0)
	for pair in pairs:
		var hero: Actor = pair[0]
		hero.face(Vector2.UP)
		var pose := Sprite2D.new()
		pose.texture = PAIR
		pose.region_enabled = true
		pose.scale = Vector2.ONE * (hero.body_height / 422.0)
		hero.add_child(pose)
		poses.append(pose)
		hero.sprite.hide()
	for frame in [0,1,2]:
		_pose(frame)
		await Director.wait(0.16)

func _pose(frame: int) -> void:
	for pose in poses:
		var elf: bool = pose.get_parent().display_name == "Elara"
		var cx: int = [280,768,1254][frame]
		pose.region_rect = Rect2(cx-160, 512 if elf else 0, 320, 512)
		pose.offset = Vector2(0, -212 if elf else -218)
		var target: Vector2 = Vector2.ONE * (pose.get_parent().body_height / 422.0)
		pose.create_tween().set_trans(Tween.TRANS_SINE).tween_property(pose, "scale", target * [1.0,0.94,0.91][frame], 0.15)

func rise() -> void:
	for frame in [1,0]:
		_pose(frame)
		await Director.wait(0.16)
	for pose in poses:
		var actor := pose.get_parent() as Actor
		actor.sprite.show()
		actor.scripted = false
		pose.queue_free()
	poses.clear()

func quiet_prayer(_actor: Node, foot: Vector2, index: int) -> void:
	if Director.busy:
		return
	await Director.begin()
	await kneel(foot)
	var old_zoom: float = Game.camera.zoom.x
	await Director.pan(foot + Vector2.UP * 84, 0.7, 1.32)
	Audio.sfx(["splash", "stone_drag", "rustle"][index], -14.0)
	await Director.say([["narrator: A single drop runs up the stone, back into the wave.", "narrator: The ground hums softly beneath your knees.", "narrator: A leaf settles in your palm. For a moment, the air smells of spring."][index]])
	await rise()
	await Director.zoom(old_zoom, 0.45)
	await Director.end()

func unite() -> void:
	seal_at = get_parent().player.position.lerp(get_parent().buddy.position, 0.5) if get_parent().buddy else get_parent().player.position
	await Director.pan(seal_at + Vector2.UP * 180, 0.6, 1.18)
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(self, "seal", 1.0, 0.85)
	t.tween_interval(1.25)
	t.tween_property(self, "seal", 0.0, 0.75)
	Audio.sfx("chime", -9.0)
	await t.finished

func _lamp(p: Vector2) -> float:
	var order := (p.x - 100.0) / 4000.0
	if entered_from_east:
		order = 1.0 - order
	return smoothstep(0.0, 0.23, welcome - order * 0.75)

func _draw_floor() -> void:
	for p in lamps:
		if p.y < 1050:
			continue
		var size := Vector2(288, 100)
		floor_light.draw_texture_rect(FX.soft_tex(), Rect2(p + Vector2(0,116) - size/2, size), false, Color(1,0.68,0.21,0.35*_lamp(p)))
	if seal < 0.001:
		return
	floor_light.draw_set_transform(seal_at, 0, Vector2(1,0.32))
	floor_light.draw_texture_rect(FX.soft_tex(), Rect2(-220,-220,440,440),false,Color(1,0.85,0.47,0.4*seal))
	for r in [162,176]:
		floor_light.draw_arc(Vector2.ZERO,r*seal,0,TAU,84,Color(1,0.88,0.52,seal),3,true)
	for k in 3:
		var dir := Vector2.from_angle(-PI/2+k*TAU/3)
		for side in [-1,1]:
			var line := PackedVector2Array()
			for j in 25:
				var u := j/24.0
				line.append((dir*151*u+dir.orthogonal()*side*40*sin(PI*u))*seal)
			floor_light.draw_polyline(line, Color(TINT[k],seal*0.22), 12, true)
			floor_light.draw_polyline(line, Color(TINT[k],seal), 5, true)
			floor_light.draw_polyline(line, Color(1,1,1,seal*0.65), 1.5, true)
	floor_light.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _garden() -> void:
	# Beams fall from breaks in the upper canopy, tapering toward the floor.
	for i in 5:
		var top := Vector2(880+i*648+30*sin(clock*0.31+i),360)
		var end := top+Vector2(-428,1200)
		var warm := Color(1.0,0.91,0.61,0.115*welcome)
		var clear := Color(warm,0)
		var mid := top.lerp(end,0.57)
		for dx in [-140,140]:
			var edge := mid + Vector2(dx,0)
			draw_polygon(PackedVector2Array([top,edge,mid]),PackedColorArray([clear,clear,warm]))
			draw_polygon(PackedVector2Array([mid,edge,end]),PackedColorArray([warm,clear,clear]))
	for j in 54:
		var t := fposmod(clock*0.075+j*0.618,1)
		var at := Vector2(175+fposmod(j*753.7,3620)+150*t+28*sin(j+clock), 694+fposmod(j*211,854)+382*t)
		var a := sin(t*PI)*welcome
		if j%4==0:
			draw_set_transform(at,clock*1.9+j,Vector2(1,0.65+0.3*sin(j+clock*4)))
			draw_colored_polygon(PackedVector2Array([Vector2(-8,0),Vector2(-2,-4),Vector2(5,-3),Vector2(8,0),Vector2(0,4)]),Color(1,0.73,0.76,a))
			draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		else:
			_glow(at,15,Color("ffbd53"),0.5*a)
			draw_circle(at,2,Color(1,0.93,0.65,a))
	for x in [1710,2570]:
		var anchor := Vector2(x,761)
		draw_set_transform(anchor,0.14*sin(clock*2.6+x)+0.11*sin(clock*1.7),Vector2.ONE)
		draw_line(Vector2.ZERO,Vector2(0,69),Color("513546"),2,true)
		draw_circle(Vector2(0,27),11,Color("53312b"))
		draw_circle(Vector2(0,26),9,Color("ffcb67"))
		draw_line(Vector2(-10,31),Vector2(10,31),Color("8f5027"),3)
		draw_rect(Rect2(-5,48,10,31),Color("eed9ad"))
		draw_rect(Rect2(-4,53,8,18),Color("a83336"))
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	if eye > 0:
		for x in [1844,1856]:
			var pt := Vector2(x,826)
			_glow(pt,18,Color("62e6ff"),eye)
			draw_line(pt-Vector2(2.5,0),pt+Vector2(2.5,0),Color(0.85,1,1,eye),3*eye,true)
	for x in [1618,2670]:
		var basket := Vector2(x,1060)
		for j in 4:
			var fruit := basket+Vector2(j*10-15, -13-8*(j%2))
			draw_circle(fruit,9,Color("572a2b"))
			draw_circle(fruit,7,Color("ed9d34") if j%2 else Color("d84437"))
			draw_circle(fruit-Vector2(2,3),2,Color("ffe1a9"))
		draw_colored_polygon(PackedVector2Array([basket+Vector2(-28,-10),basket+Vector2(28,-10),basket+Vector2(19,2),basket+Vector2(-19,2)]),Color("99582e"))
		draw_line(basket+Vector2(-28,-10),basket+Vector2(28,-10),Color("efbb65"),4)

