extends CanvasLayer
## Crosswind follows the view so the same weather covers the whole map.
var air := Node2D.new()
var strength := 1.0
var age := 0.0
var travel := 0.0
var gust := 0.0
var room: Level


var surfaces: Array[ShaderMaterial] = []
var cloud := ShaderMaterial.new()
var drift := 0.0


func _ready() -> void:
	layer = 6
	room = get_parent()
	var shade := ColorRect.new()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cloud.shader = Shader.new()
	cloud.shader.code = """
shader_type canvas_item;
uniform vec2 origin;
uniform float storm;
uniform float gust;

float hash21(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031, .1030, .0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash21(i), hash21(i+vec2(1,0)), f.x),
	           mix(hash21(i+vec2(0,1)), hash21(i+vec2(1,1)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * vec2(3.4, 3.0) + origin;
	p.y -= p.x * .22;
	float n = noise2(p)*.68 + noise2(p*2.3)*.24 + noise2(p*5.1)*.08;
	COLOR = vec4(.055,.085,.21, storm * (.21 + .12*gust) * smoothstep(.30,.70,n));
}
"""
	shade.material = cloud
	add_child(shade)
	add_child(air)
	air.draw.connect(_leaves)
	_collect_surfaces.call_deferred()
	_process(0.0)


func _collect_surfaces() -> void:
	for sprite in room.find_children("*", "Sprite2D", true, false):
		var mat := sprite.material as ShaderMaterial
		if mat and mat.shader in [Foliage.SHADER, Foliage.HEARTWOOD_SHADER] and not surfaces.has(mat):
			surfaces.append(mat)


func _process(delta: float) -> void:
	age += delta
	gust = Audio.gust_strength * strength
	_brace(room.player, delta)
	if is_instance_valid(room.buddy):
		_brace(room.buddy, delta)
	if room.level_id == "clearing" and is_instance_valid(room.get("knate")):
		_brace(room.get("knate"), delta)
	for mat in surfaces:
		mat.set_shader_parameter("surge", gust)
	air.modulate.a = strength
	travel += delta * strength * (0.16 + 0.52 * gust)
	drift += delta * strength * (0.36 + 0.95 * gust)
	var flash := Audio.lightning * Settings.flash_strength
	var center := room.camera.get_screen_center_position() if room.camera else Vector2.ZERO
	cloud.set_shader_parameter("origin", center / 560.0 - Vector2(drift, drift * 0.17))
	cloud.set_shader_parameter("storm", strength * (1.0 - flash))
	cloud.set_shader_parameter("gust", gust)
	var tint := Color(0.78, 0.85, 0.99).lerp(Color(0.69, 0.77, 0.97), gust)
	room.modulate = Color.WHITE.lerp(tint, strength).lerp(Color(1.24, 1.31, 1.43), flash * 0.86)
	air.queue_redraw()


# Anchors are the planted foot line and body centre, not the coat/ponytail bounds.
const WIND_SHEETS := {
	"Knate": preload("res://assets/characters/wind/knate_gust.png"),
	"Elara": preload("res://assets/characters/wind/elara_gust.png")
}


const IDLE_SHEETS := {
	"Knate": preload("res://assets/characters/wind/knate_gust_idle.png"),
	"Elara": preload("res://assets/characters/wind/elara_gust_idle.png")
}


func _install_wind_animations(actor: Actor) -> void:
	var sprite := actor.sprite
	var elf := actor.display_name == "Elara"
	var sheet: Texture2D = WIND_SHEETS[actor.display_name]
	var centers := [92, 107, 96, 103] if elf else [99, 108, 101, 103]
	var soles := [173, 174, 179, 177] if elf else [181, 179, 175, 174]
	var frames := sprite.sprite_frames.duplicate() as SpriteFrames
	_add_cycle(frames, sprite.offset, "run_gust_", sheet, centers, soles, 8.5 if elf else 8.0)
	var stance := [98, 112, 99, 99] if elf else [92, 102, 99, 90]
	var baseline := [182, 177, 178, 177] if elf else [186, 185, 183, 184]
	_add_cycle(frames, sprite.offset, "idle_gust_", IDLE_SHEETS[actor.display_name], stance, baseline, 5.0 if elf else 4.4)
	var standing := preload("res://assets/characters/wind/elara_raise.png") if elf else preload("res://assets/characters/wind/knate_raise.png")
	var walking := preload("res://assets/characters/wind/elara_raise_walk.png") if elf else preload("res://assets/characters/wind/knate_raise_walk.png")
	_add_cycle(frames, sprite.offset, "idle_raise_", standing,
		[95, 110, 95, 96] if elf else [91, 103, 98, 90], [185, 185, 185, 186] if elf else [186, 185, 184, 185], 0.0)
	_add_cycle(frames, sprite.offset, "run_raise_", walking, centers,
		[176, 175, 179, 177] if elf else [182, 179, 177, 174], 0.0)
	var previous := sprite.animation
	var index := sprite.frame
	var progress := sprite.frame_progress
	sprite.sprite_frames = frames
	sprite.play(previous)
	sprite.set_frame_and_progress(index, progress)


func _add_cycle(frames: SpriteFrames, origin: Vector2, prefix: String, sheet: Texture2D,
		centers: Array, soles: Array, fps: float) -> void:
	for row in 4:
		var action := prefix + str(["left", "right", "down", "up"][row])
		frames.add_animation(action)
		if fps > 0.0:
			frames.set_animation_speed(action, fps)
		else:
			frames.set_animation_loop(action, false)
		for col in 4:
			var frame := AtlasTexture.new()
			frame.atlas = sheet
			frame.region = Rect2(col*200, row*200, 200, 200)
			frame.filter_clip = true
			frame.margin = Rect2(-origin - Vector2(centers[row], soles[row]), Vector2(500, 500))
			frames.add_frame(action, frame)


func _brace(actor: Actor, delta: float) -> void:
	if not is_instance_valid(actor) or not actor.mat:
		return
	actor.wind_load = smoothstep(0.48, 0.98, gust)
	var sprite := actor.sprite
	if (actor is Player or actor is Companion) and WIND_SHEETS.has(actor.display_name) and not actor.has_anim("run_gust_left"):
		_install_wind_animations(actor)
	if actor.has_anim("idle_raise_left"):
		actor.update_wind_guard(gust, delta)
	var anim := String(sprite.animation)
	if anim.contains("_gust_") or anim.contains("_raise_"):
		actor.mat.set_shader_parameter("wind_pose", Vector4(-1, 0, 0, 0))
		return
	if actor.dead or sprite.flip_h or not (anim.begins_with("idle_") or anim.begins_with("run_") or anim.begins_with("walk_")):
		actor.mat.set_shader_parameter("wind_pose", Vector4.ZERO)
		return
	var frame := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame) as AtlasTexture
	if not frame:
		actor.mat.set_shader_parameter("wind_pose", Vector4.ZERO)
		return
	var elara := actor.display_name == "Elara"
	var facing := -1.0 if anim.ends_with("_left") else (1.0 if anim.ends_with("_right") else (2.0 if anim.ends_with("_up") else 0.0))
	var phase := age * (12.0 if elara else 10.5) + (1.7 if elara else 0.0)
	var rect := frame.region
	actor.mat.set_shader_parameter("wind_frame", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
	actor.mat.set_shader_parameter("wind_pose", Vector4(0.13 * strength + 0.87 * gust, phase, facing, float(elara)))


func _leaves() -> void:
	var screen := get_viewport().get_visible_rect().size
	# Narrow ribbons of mist race ahead of the loose leaves.
	for i in 5:
		var x := fposmod(i * 0.43 + travel * (0.69 + i * 0.08), 1.0)
		var front := Vector2((x * 1.6 - 0.1) * screen.x, (0.05 + i * 0.18 + x * 0.12) * screen.y)
		var power := (0.14 + gust * 0.86) * sin(PI * x)
		var prev := front
		for j in 24:
			var t := (j + 1) / 24.0
			var wave := 42.0 * sin(t * PI) * sin(6 * t + age * 2 + i)
			var point := front + Vector2(-t * (320 + i * 58), wave - 90 * t)
			var taper := sin(PI * (t - 0.02))
			air.draw_line(prev, point, Color(0.83,0.95,1,0.31 * power * taper), 1.0 + taper * 6, true)
			var split := Vector2(0, 8 + taper * 18)
			air.draw_line(prev + split, point + split, Color(0.83,0.95,1,0.20 * power * taper), 2, true)
			prev = point
	for i in 144:
		var depth := 0.5 + (i % 9) * 0.106
		var x := fposmod(0.618 * i + travel * depth, 1.0)
		var phase := age * 3.5 + i * 1.6 + x * 5.0
		var y := fposmod(i * 0.3791 + 0.19 * x, 1.0)
		var opacity := 1.0 if i < 66 else gust
		if opacity < 0.02:
			continue
		var pos := screen * Vector2(x * 1.42 - 0.16, y * 1.2 - 0.1)
		pos.y += 32 * sin(phase)
		var axis := Vector2.from_angle(0.16 + 0.20 * cos(phase))
		if i % 5 == 0:
			var prev := pos
			for j in 10:
				var t := (j + 1) * 0.1
				var point := pos - axis * t * depth * (90 + 220 * gust)
				point.y += 24 * t * t * sin(phase)
				var fade := sin(PI * (t - 0.05))
				air.draw_line(prev, point, Color(0.78,0.94,1.0,0.32*fade*gust), 0.7 + depth * fade * 2.0, true)
				prev = point
		else:
			var tip := axis.rotated(sin(phase*1.9) * 0.86) * depth * depth * 13
			var side := tip.orthogonal() * (0.08 + 0.32 * absf(sin(phase*2.3)))
			var ink := Color("a8c869") if i % 3 else Color("254a49")
			if i % 7 == 0:
				ink = Color("dfa058")
			ink.a = 0.82 * opacity
			air.draw_colored_polygon(PackedVector2Array([pos-tip, pos+side-tip*0.25, pos+tip, pos-side*0.65]), ink)
