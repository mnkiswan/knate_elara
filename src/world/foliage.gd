class_name Foliage
extends RefCounted
## Wind for plants. `sway()` puts the shared sway shader on one sprite;
## `wake_level()` finds the painted flower/grass props already in a map (by
## their size on the prop sheet) and lets them move in the breeze too.

const SHADER := preload("res://shaders/foliage_sway.gdshader")
## Prop-sheet sizes of tall flowers, lavender, reeds and flower clumps.
const PLANT_SIZES := [Vector2(109, 205), Vector2(109, 206), Vector2(111, 205), Vector2(56, 91),
	Vector2(59, 85), Vector2(69, 79), Vector2(81, 70), Vector2(90, 61), Vector2(55, 55), Vector2(35, 53),
	Vector2(41, 48), Vector2(44, 56), Vector2(32, 42), Vector2(67, 45), Vector2(105, 80), Vector2(208, 78),
	Vector2(80, 67), Vector2(152, 133)]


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


const HEARTWOOD_SHADER := preload("res://shaders/heartwood_seasons.gdshader")
const MASKS := preload("res://data/canopy_cells.gd")
# Fraction of each atlas sprite occupied by its crown, above branches and buildings.
const CROWNS := {
	Vector2(753, 808): 0.78, Vector2(701, 1010): 0.61, Vector2(1890, 2016): 0.63,
	Vector2(697, 978): 0.47, Vector2(903, 947): 0.72, Vector2(856, 881): 0.67,
	Vector2(867, 854): 0.50, Vector2(873, 766): 0.49, Vector2(1312, 1417): 0.22,
	Vector2(288, 310): 0.85, Vector2(296, 304): 0.85, Vector2(296, 302): 0.85,
	Vector2(249, 255): 0.80,
}


static func wake_level(lvl: Node) -> int:
	var n := 0
	var world := lvl.get_node_or_null("World")
	if not world:
		return 0
	var materials := {}
	for c in world.get_children():
		var s := c as Sprite2D
		if not s or not s.texture:
			continue
		if s.material and not (s.material is ShaderMaterial and s.material.shader == HEARTWOOD_SHADER):
			continue
		var rect := s.region_rect if s.region_enabled else Rect2(Vector2.ZERO, s.texture.get_size())
		var height: float = CROWNS.get(rect.size, 0.0) if s.region_enabled else 0.0
		if s.texture.resource_path.get_file().begins_with("tree_"):
			height = 0.7
		if height > 0.0:
			var hedge := s.is_in_group("orchard_hedges")
			var key := [s.texture, rect, s.material, hedge]
			if not materials.has(key):
				var mat := ShaderMaterial.new()
				mat.shader = HEARTWOOD_SHADER
				if lvl is Level and lvl.arrival_wind():
					mat.set_shader_parameter("gale", 1.0)
					mat.set_shader_parameter("hedge", hedge)
				mat.set_shader_parameter("crown", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y * height))
				materials[key] = mat
			s.material = materials[key]
			n += 1
		elif s.region_enabled and rect.size in PLANT_SIZES and not s.material:
			sway(s)
			n += 1
	return n


static func bind_painted_crowns(s: Sprite2D) -> void:
	var path := s.texture.resource_path.trim_prefix("res://assets/levels/")
	if not MASKS.MAPS.has(path):
		return
	var spec: Array = MASKS.MAPS[path]
	var bytes := Marshalls.base64_to_raw(spec[2]).decompress(spec[0] * spec[1], FileAccess.COMPRESSION_DEFLATE)
	var mask := Image.create_from_data(spec[0], spec[1], false, Image.FORMAT_R8, bytes)
	if not s.material:
		s.material = ShaderMaterial.new()
		s.material.shader = HEARTWOOD_SHADER
	s.material.set_shader_parameter("canopy_mask", ImageTexture.create_from_image(mask))
	s.material.set_shader_parameter("painted_crowns", true)
	var room := s.get_parent().get_parent()
	if room is Level and room.arrival_wind():
		s.material.set_shader_parameter("gale", 1.0)
