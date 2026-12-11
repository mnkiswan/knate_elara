class_name Torch
extends Node2D
## Flickering flame + warm light. Purple variant for necromantic braziers.

@export var color := Color(1.0, 0.62, 0.3)
@export var energy := 1.1
@export var light_scale := 7.0
@export var flame := true

var _light: PointLight2D
var _t := 0.0


func _ready() -> void:
	z_index = 5
	_light = PointLight2D.new()
	_light.texture = FX.soft_tex()
	_light.texture_scale = light_scale
	_light.color = color
	_light.energy = energy
	_light.blend_mode = Light2D.BLEND_MODE_ADD
	add_child(_light)
	if flame:
		var p := CPUParticles2D.new()
		p.texture = FX.soft_tex()
		p.amount = 18
		p.lifetime = 0.7
		p.direction = Vector2.UP
		p.spread = 12
		p.gravity = Vector2(0, -90)
		p.initial_velocity_min = 30
		p.initial_velocity_max = 70
		p.scale_amount_min = 0.25
		p.scale_amount_max = 0.55
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
		g.colors = PackedColorArray([Color(1, 0.95, 0.7, 0.9), color, Color(color.r * 0.6, color.g * 0.3, color.b * 0.5, 0.0)])
		p.color_ramp = g
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		p.material = m
		add_child(p)
	_t = randf() * 10.0


func _process(delta: float) -> void:
	_t += delta
	_light.energy = energy * (0.88 + 0.12 * sin(_t * 9.0) + 0.06 * sin(_t * 23.0))
