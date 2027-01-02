extends Node
## Capture the last displayed cel once per render, after physics and wind updates.
## Playback, attack markers and collision stay on the live sprite.
var sprite: AnimatedSprite2D
var mat: ShaderMaterial
var last: AtlasTexture
var last_action := ""
var atlas_padding := 0.0
var last_padding := 0.0
var last_head := Vector2.ZERO
var last_wind := Vector4.ZERO
var elapsed := 0.0
var duration := 0.0


func _ready() -> void:
	sprite = get_parent()
	mat = sprite.material
	process_priority = 100
	mat.set_shader_parameter("hero", true)
	if sprite.get_parent().display_name == "Elara":
		sprite.animation_changed.connect(_fit_ponytail)
		_fit_ponytail()


# Reaction sheets and the rightward dash include 32 extra pixels on the trailing side.
func _fit_ponytail() -> void:
	var padding := 32.0 if sprite.animation == &"dash_right" or _reaction(sprite.animation) else 0.0
	sprite.offset.x += atlas_padding - padding
	atlas_padding = padding


func _reaction(action: String) -> bool:
	return action.begins_with("hurt_") or action.begins_with("knockback_") or action.begins_with("death_")


# Head centres relative to the planted stance. The motion falls off at the boots.
func _head(action: String, wind: Vector4) -> Vector2:
	var side := -1.0 if action.ends_with("_left") else (1.0 if action.ends_with("_right") else 0.0)
	var running := action.begins_with("run")
	var elf: bool = sprite.get_parent().display_name == "Elara"
	var lean := 15.0 if running else 0.0
	var drop := 4.0 if running else 0.0
	if action.begins_with("walk_"):
		lean = 4.0
		drop = 3.0 if sprite.frame % 2 == 0 else 0.0
	elif action.contains("_raise_"):
		lean = (12.0 if running else 1.0) + sprite.frame * 3.5
		drop = 6.0 + sprite.frame * 2.0
	elif action.contains("_gust_"):
		lean = 22.0 if running else 16.0
		drop = 13.0 + [0.0, 6.0, 10.0, 5.0][sprite.frame]
	elif action.begins_with("hurt_"):
		lean = [3.0, 24.0, 3.0][sprite.frame]
		drop = [6.0, 18.0, 6.0][sprite.frame]
	elif action.begins_with("knockback_"):
		lean = [3.0, -27.0, 38.0, 24.0][sprite.frame]
		drop = [6.0, -8.0, 32.0, 18.0][sprite.frame]
	elif action.begins_with("death_"):
		lean = [6.0, 24.0, 45.0, 61.0][sprite.frame]
		drop = [8.0, 24.0, 50.0, 66.0][sprite.frame]
	elif action.begins_with("dash"):
		lean = [13.0, 23.0, 28.0, 16.0][sprite.frame]
		drop = [21.0, 12.0, 28.0, 13.0][sprite.frame]
	elif action.begins_with("attack"):
		lean = 12.0
		drop = 9.0
	if elf and running and action.contains("_raise_"):
		lean -= 9.0
	return Vector2(side * lean, drop) + Vector2(-9, 4.5) * maxf(wind.x, 0.0)


func _duration(action: String) -> float:
	if action.begins_with("death_"):
		return 0.055 if action != last_action else 0.105
	if _reaction(action):
		return 0.026 if action != last_action else 0.045
	if action != last_action:
		if action.begins_with("dash"):
			return 0.024
		if last_action.begins_with("dash"):
			return 0.03 if action.begins_with("attack") else 0.055
		if action.begins_with("attack"):
			return 0.035
		if action.get_slice("_", action.count("_")) != last_action.get_slice("_", last_action.count("_")):
			return 0.045
		if action.begins_with("walk_") or last_action.begins_with("walk_"):
			return 0.09 if action.begins_with("idle") else 0.072
		return 0.085 if action.begins_with("idle") else 0.062
	if action.begins_with("walk_"):
		return 0.046
	if action.contains("_raise_"):
		return 0.076
	if action.begins_with("idle"):
		return 0.065 if action.contains("_gust_") else 0.085
	# Keep the blade and the released projectile crisp.
	return 0.0


func _process(delta: float) -> void:
	var cel := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame) as AtlasTexture
	if not cel or sprite.flip_h or not sprite.is_visible_in_tree() or sprite.material != mat:
		last = null
		duration = 0.0
		mat.set_shader_parameter("previous_weight", 0.0)
		return
	var pose = mat.get_shader_parameter("wind_pose")
	var wind: Vector4 = pose if pose is Vector4 else Vector4.ZERO
	if cel != last:
		var action := String(sprite.animation)
		var head := _head(action, wind)
		duration = _duration(action) if last else 0.0
		elapsed = delta * 0.5
		if duration > 0.0:
			var rect := last.region
			var shift := cel.margin.position - last.margin.position
			shift.x += last_padding - atlas_padding
			mat.set_shader_parameter("previous_sheet", last.atlas)
			mat.set_shader_parameter("previous_rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
			mat.set_shader_parameter("previous_wind", last_wind)
			mat.set_shader_parameter("previous_shift", shift)
			rect = cel.region
			mat.set_shader_parameter("blend_rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
			var motion := head - last_head
			mat.set_shader_parameter("head_motion", motion)
			mat.set_shader_parameter("foot_line", -sprite.offset.y - cel.margin.position.y)
			var pad := Vector2(28, 12) if last_wind.x > 0.0 else Vector2.ZERO
			var lo := (shift + pad).max(Vector2.ZERO)
			var hi := (last.region.size - shift - rect.size + pad).max(Vector2.ZERO)
			lo += motion.abs()
			hi += motion.abs()
			mat.set_shader_parameter("blend_padding", Vector4(lo.x, lo.y, hi.x, hi.y))
		last_padding = atlas_padding
		last_head = head
		last = cel
		last_action = action
	else:
		elapsed += delta
	last_wind = wind
	mat.set_shader_parameter("previous_weight", 1.0 - smoothstep(0.0, duration, elapsed) if duration > 0.0 else 0.0)
