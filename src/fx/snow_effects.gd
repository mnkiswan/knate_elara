extends RefCounted

const CIRCLE := preload("res://shaders/circular_pattern.gdshader")
const GLOW := preload("res://shaders/sun_pulse_glow.gdshader")


static func sigil(parent: Node2D, center: Vector2, radius: float, tint: Color, duration := 0.0) -> ColorRect:
	var rect := _surface(parent, center, Vector2.ONE * radius * 2.0, CIRCLE)
	var mat := rect.material as ShaderMaterial
	mat.set_shader_parameter("color1", tint)
	mat.set_shader_parameter("color2", Color(tint, 0.14))
	if duration > 0.0:
		var tween := rect.create_tween()
		tween.tween_method(func(value: float) -> void: mat.set_shader_parameter("progress", value),
			0.42, 1.0, duration)
		tween.tween_callback(rect.queue_free)
	return rect


static func beacon(parent: Node2D, center: Vector2, size_: Vector2, tint: Color) -> ColorRect:
	var rect := _surface(parent, center, size_, GLOW)
	var mat := rect.material as ShaderMaterial
	mat.set_shader_parameter("color", tint)
	return rect


static func _surface(parent: Node2D, center: Vector2, size_: Vector2, effect: Shader) -> ColorRect:
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.size = size_
	var mat := ShaderMaterial.new()
	mat.shader = effect
	rect.material = mat
	parent.add_child(rect)
	rect.global_position = center - size_ * 0.5
	return rect
