class_name SnakeTank
extends Snake
## Stonescale Serpent (blue): slow, heavy, shrugs off knockback. It rears up
## (a big red circle marks where its head will land) and slams the ground:
## the circle hurts a lot, and a shockwave ring rolls out after it, so back
## off or time it. After a slam its head is stuck for a moment and its scales
## are cracked open: every hit then does +1 damage.

@export var slam_radius := 115.0
@export var wave_radius := 260.0
@export var wave_damage := 1

var _warn: Node2D
var _exposed := 0.0
var _was_windup := false


func _tick(delta: float) -> void:
	_exposed = maxf(0.0, _exposed - delta)
	super._tick(delta)
	var winding := state == S.WINDUP
	if winding and not _was_windup:
		_warn = FX.telegraph(_impact_point(), slam_radius, windup_time + 0.15, Color(1.0, 0.25, 0.15, 0.7))
		FX.telegraph(_impact_point(), wave_radius, windup_time + 0.15, Color(1.0, 0.6, 0.2, 0.25))
		Audio.sfx_at("stone_drag", global_position, -6.0)
	elif not winding and _was_windup and state != S.ATTACK and is_instance_valid(_warn):
		_warn.queue_free()   # interrupted before the slam
	_was_windup = winding
	if mat:
		mat.set_shader_parameter("tint_color", Color(1.4, 1.2, 0.5))
		if state != S.WINDUP:
			mat.set_shader_parameter("tint", 0.35 if _exposed > 0.0 else 0.0)
		else:
			mat.set_shader_parameter("tint_color", Color(1.6, 0.45, 0.4))


func _impact_point() -> Vector2:
	return global_position + facing * strike_reach + Vector2(0, -10)


func _do_strike() -> void:
	_hit_done = true
	var center := _impact_point()
	var hits := Combat.strike(self, center, slam_radius, attack_damage, 560.0, true)
	FX.dust(center, Color(0.6, 0.62, 0.7, 0.9), 22)
	FX.ring(center, slam_radius * 1.2, Color(1.0, 0.7, 0.4, 0.9), 0.3)
	FX.ring(center, wave_radius, Color(0.75, 0.85, 1.0, 0.8), 0.45)
	Audio.sfx_at("slam", global_position)
	Game.shake(0.35)
	# The shockwave reaches the outer ring a beat later.
	get_tree().create_timer(0.14, false).timeout.connect(func() -> void:
		if is_instance_valid(self) and not dead:
			Combat.strike(self, center, wave_radius, wave_damage, 380.0, false, hits))
	_exposed = recover_time + 0.4


func take_hit(hit: Combat.Hit) -> bool:
	if _exposed > 0.0:
		hit.damage += 1
		hit.heavy = true
	return super.take_hit(hit)
