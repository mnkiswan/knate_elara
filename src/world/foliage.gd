class_name Foliage
extends RefCounted
## Wind for plants. `sway()` puts the shared sway shader on one sprite;
## `wake_level()` finds the painted flower/grass props already in a map (by
## their size on the prop sheet) and lets them move in the breeze too.

const SHADER := preload("res://shaders/foliage_sway.gdshader")
## Prop-sheet sizes of tall flowers, lavender, reeds and flower clumps.
const PLANT_SIZES := [Vector2(109, 205), Vector2(109, 206), Vector2(111, 205), Vector2(56, 91),
	Vector2(59, 85), Vector2(69, 79), Vector2(81, 70), Vector2(90, 61), Vector2(55, 55), Vector2(35, 53),
	Vector2(41, 48), Vector2(44, 56), Vector2(32, 42), Vector2(67, 45)]


static func sway(s: Sprite2D, strength := -1.0) -> void:
	var h := s.region_rect.size.y if s.region_enabled else float(s.texture.get_height())
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("height", maxf(h, 20.0))
	# Feet of the sprite in its local space (works for centred and offset sprites).
	var centre_y := s.offset.y if s.centered else s.offset.y + h * 0.5
	m.set_shader_parameter("base", centre_y + h * 0.5)
	m.set_shader_parameter("strength", strength if strength >= 0.0 else clampf(h * 0.035, 1.5, 8.0))
	m.set_shader_parameter("speed", randf_range(1.3, 2.0))
	m.set_shader_parameter("phase", s.global_position.x * 0.004 + randf() * 0.6)
	s.material = m


static func wake_level(lvl: Node) -> int:
	var n := 0
	var world := lvl.get_node_or_null("World")
	if world == null:
		return 0
	for c in world.get_children():
		var s := c as Sprite2D
		if s == null or not s.region_enabled or s.material != null:
			continue
		if s.region_rect.size in PLANT_SIZES:
			sway(s)
			n += 1
	return n
