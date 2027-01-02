extends Node2D
## A window into the actual clearing, framed by the four points of Aldric's seal.
const PROJECTION := Vector2(1.0, 0.79)
const WAVE_SPEED := 1950.0
var wave_radius := 0.0
var socket := 0.0
var opening := 0.0
var flare := 0.0
var _age := 0.0
var _window := Sprite2D.new()
var _rim := ShaderMaterial.new()
var _lamp := PointLight2D.new()


func _ready() -> void:
	_window.texture = preload("res://assets/levels/clearing/bg_0_0_0.webp")
	_rim.shader = preload("res://shaders/heartwood_gate.gdshader")
	_window.material = _rim
	add_child(_window)
	var stone := Sprite2D.new()
	stone.texture = preload("res://assets/levels/prologue/well_rim.png")
	stone.scale = Vector2(448,368) / stone.texture.get_size()
	stone.position.y = -3
	add_child(stone)
	stone.modulate.a = 0.0
	create_tween().tween_property(stone, "modulate:a", 1.0, 1.35)
	_lamp.texture = FX.soft_tex()
	_lamp.texture_scale = 16
	_lamp.color = Color("99faff")
	add_child(_lamp)
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	# The dark socket needs normal blending.
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_MIX
	material = glow
	_window.hide()


func _process(delta: float) -> void:
	_age += delta
	_window.visible = opening > 0.002
	_window.scale = Vector2(464, 284) / _window.texture.get_size() * opening
	_rim.set_shader_parameter("age", _age)
	_rim.set_shader_parameter("flare", flare)
	_lamp.energy = opening * (0.56 + 0.08*sin(_age*3.0) + flare)
	queue_redraw()


func _draw() -> void:
	if wave_radius > 0.0 and wave_radius < 2300.0:
		draw_set_transform(Vector2.ZERO, 0.0, PROJECTION)
		var opacity := 1.0 - smoothstep(1130.0,2300.0,wave_radius)
		for i in 3:
			var radius := wave_radius - i * 145.0
			if radius < 80.0:
				continue
			var hue := Color("8beaff") if i != 1 else Color("c99cff")
			var intensity := opacity / (1.0 + i)
			draw_circle(Vector2.ZERO,radius-32,Color(hue,0.16*intensity),false,66.0,true)
			draw_circle(Vector2.ZERO,radius,Color(hue,0.48*intensity),false,17.0,true)
			draw_circle(Vector2.ZERO,radius,Color(0.94,1.0,1.0,intensity),false,5.0,true)
		for i in 72:
			var dir := Vector2.from_angle(i * 2.4)
			var tip := wave_radius - 125.0 * sin(i*1.6)
			if tip > 240.0:
				draw_line(dir*tip,dir*(tip-65.0-i%7*17),Color(0.78,1,1,0.64*opacity),3.0,true)
		draw_set_transform(Vector2.ZERO)
	if socket > 0.0:
		draw_set_transform(Vector2.ZERO,0.0,Vector2(1.0,0.635))
		draw_circle(Vector2.ZERO,181,Color(0.06,0.022,0.12,socket),true,-1,true)
		draw_circle(Vector2.ZERO,179,Color(0.78,0.58,1.0,socket),false,3,true)
		for i in 4:
			draw_arc(Vector2.ZERO,165-i*9,0,TAU,96,Color(0.29,0.14,0.45,socket*(0.58-i*0.12)),3,true)
		draw_set_transform(Vector2.ZERO)
	if opening < 0.002:
		return
	var radii := Vector2(163,100) * opening
	for i in 64:
		var phase := fposmod(i * 0.618 - _age * (0.35 + 0.035*(i%6)), 1.0)
		var a := i * 2.4 + _age * 1.3 + phase
		var pos := Vector2.from_angle(a) * radii * (1.09 + phase*phase*1.2)
		var tail := Vector2.from_angle(a+0.10*phase) * radii * (1.09 + phase*phase*1.34)
		var c := Color("ffd987") if i%3 == 0 else Color("9bfaff")
		c.a = opening * sin(phase*PI)
		draw_line(pos,tail,c,1.7,true)
		draw_circle(pos,2.3,c)
