extends CanvasLayer
## Low-angle reverse shot of the basement well. All beats share one clock.
const MORNING := preload("res://src/fx/heartwood_morning.gd")
var morning := MORNING.new()
const WIND_CUT := 6.0
const REACTION := 5.0
const HOLD := 2.0
const STORM := 5.5
const OPEN := 11.65
const BURST := 13.5
const END := BURST + 4.35
var birds := AudioStreamPlayer.new()
var frame := Node2D.new()
var sky := Sprite2D.new()
var gate := Sprite2D.new()
var rim := ShaderMaterial.new()
var light := Sprite2D.new()
var boy := Sprite2D.new()
var sparks := Node2D.new()
const SPIRAL := preload("res://src/fx/portal_gale.gd")
var spiral: SPIRAL
var time := -MORNING.LENGTH
var veil := ColorRect.new()


func _ready() -> void:
	layer = 3
	add_child(frame)
	sky.texture = preload("res://assets/levels/clearing/arrival_sky.png")
	var wind := ShaderMaterial.new()
	wind.shader = preload("res://shaders/arrival_canopy.gdshader")
	wind.set_shader_parameter("clear_day", preload("res://assets/levels/clearing/clear_canopy.png"))
	wind.set_shader_parameter("flash_strength", Settings.flash_strength)
	sky.material = wind
	birds.stream = preload("res://assets/audio/sfx/clear_canopy.ogg")
	birds.bus = "Ambience"
	add_child(birds)
	add_child(morning)
	frame.add_child(sky)
	light.texture = FX.soft_tex()
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light.material = blend
	frame.add_child(light)
	gate.texture = preload("res://assets/levels/prologue/bg_0_0_0.webp")
	rim.shader = preload("res://shaders/heartwood_gate.gdshader")
	rim.set_shader_parameter("window_center", Vector2(1810, 2360) / gate.texture.get_size())
	rim.set_shader_parameter("window_radius", 0.245)
	gate.material = rim
	frame.add_child(gate)
	boy.texture = preload("res://assets/characters/knate/arrival_fall.png")
	boy.hframes = 4
	boy.vframes = 2
	frame.add_child(boy)
	frame.add_child(sparks)
	sparks.draw.connect(_magic)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	advance(time)


# The camera turns to Elara for five seconds after the title.
func advance(real_time: float) -> void:
	# Clouds keep moving during the reaction. Resume at the second lightning cue.
	var t := real_time - HOLD * smoothstep(WIND_CUT, WIND_CUT + REACTION, real_time)
	sky.material.set_shader_parameter("wind_cut",real_time-t)
	if real_time >= WIND_CUT and real_time < WIND_CUT + REACTION:
		if morning.storm_time < 0:
			morning.flutter.play()
		morning.storm_time = real_time - WIND_CUT
		morning.queue_redraw()
	elif real_time >= WIND_CUT + REACTION and morning.storm_time >= 0:
		morning.storm_time = -1
		morning.queue_redraw()

	if time < -2.5 and t >= -2.5:
		birds.play()
	if t < 0:
		morning.advance(t + MORNING.LENGTH)
		birds.volume_db = linear_to_db(maxf(0.001, smoothstep(-2.5,-0.2,t)))
	elif time < 0:
		morning.advance(MORNING.LENGTH)
	if time < STORM and t >= 0:
		birds.volume_db = linear_to_db(maxf(0.001, 1.0 - smoothstep(3.2, STORM, t)))
	if time < STORM and t >= STORM:
		birds.stop()
	if time < OPEN and t >= OPEN:
		spiral = SPIRAL.new()
		frame.add_child(spiral)
	if time < BURST and t >= BURST:
		spiral.burst = 0.0
	time = t
	_update_shot()


func _update_shot() -> void:
	var size := get_viewport().get_visible_rect().size
	var unit := minf(size.x / 1500.0, size.y / 1000.0)
	var shock := maxf(time - BURST, 0.0)
	var force := exp(-shock * 4.0) if time >= BURST else 0.0
	var opening := smoothstep(OPEN, BURST, time) * (1.0 - smoothstep(1.65, 3.65, shock))
	frame.position = size * 0.5 + unit * force * 19 * Vector2(sin(time*42), cos(time*37))
	frame.scale = Vector2.ONE * unit
	var cover := maxf(size.x / sky.texture.get_width(), size.y / sky.texture.get_height()) / unit
	sky.scale = Vector2.ONE * cover * (1.055 + 0.11 * smoothstep(0, BURST, time) + force * 0.035)
	sky.material.set_shader_parameter("clock", time)
	sky.material.set_shader_parameter("gust", opening + force)
	sky.position = Vector2(-22 + maxf(time, -2.0) * 3.1, 9 * sin(time * 0.7))
	sky.modulate = Color.WHITE.lerp(Color(0.60, 0.66, 0.83), opening)
	gate.position = Vector2(0, -85)
	if is_instance_valid(spiral):
		spiral.position = gate.position
	gate.visible = opening > 0.001
	gate.scale = Vector2(685, 630) / gate.texture.get_size() * (opening + force * 0.18)
	rim.set_shader_parameter("age", time)
	rim.set_shader_parameter("flare", force)
	light.position = gate.position
	light.scale = Vector2.ONE * (18.0 + force * 16)
	var charge := smoothstep(9.68, OPEN, time) * (1.0 - smoothstep(OPEN, BURST, time))
	light.modulate = Color(0.66, 0.59, 1.0, 0.58 * opening + 0.26 * charge)
	var u := clampf((shock - 0.13) / 4.22, 0.0, 1.0)
	boy.visible = u > 0.0
	boy.frame = clampi(int(u * 8.0), 0, 7)
	boy.position = gate.position + Vector2(76 * sin(TAU * u), 205 * u + 120 * pow(u, 6))
	boy.rotation = -0.32 * sin(PI * u * 2.5)
	boy.scale = Vector2.ONE * (0.09 + 0.72 * u + 1.55 * pow(u, 7))
	boy.modulate = Color(0.68,0.66,0.95, smoothstep(0, 0.1, u)).lerp(Color.WHITE, smoothstep(0.12,0.55,u))
	sparks.queue_redraw()
	veil.color = Color(0.8, 0.93, 1.0, force * 0.7 * Settings.flash_strength + smoothstep(END - 0.22, END, time))


func _magic() -> void:
	if not boy.visible:
		return
	for i in 38:
		var u := fposmod(i * 0.618 + time * 0.67, 1.0)
		var angle := i * 2.4 + time * 1.8
		var p := boy.position + Vector2.from_angle(angle) * (48 + boy.scale.x * 198) - Vector2(0, u * 190)
		var r := (4 + i % 8) * sin(u * PI)
		var c := Color(0.82, 1, 1, 0.93) if i % 2 else Color(1, 0.82, 0.46, 0.95)
		sparks.draw_circle(p, r*1.6, Color(0.56,0.38,1,0.20))
		sparks.draw_line(p-Vector2.UP*r, p+Vector2.UP*r, c, 2.5, true)
		sparks.draw_line(p-Vector2.RIGHT*r*0.62, p+Vector2.RIGHT*r*0.62, c, 2.5, true)
