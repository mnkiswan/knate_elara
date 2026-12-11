extends "res://src/actors/enemy_isolde.gd"

const ARROW := preload("res://assets/fx/arrow.png")
var _aim := Vector2.ZERO
var _preview: Line2D


func _do_chase(delta: float) -> void:
	if is_instance_valid(target) and target != self:
		var to := target.global_position - global_position
		if _cd <= 0.0 and to.length() <= attack_range and _clear_shot(target.global_position):
			set_facing(to)
			_aim = to.normalized()
			state = S.WINDUP
			_t = windup_time
			_warning_line()
			return
	var reach := attack_range
	attack_range = 0.0
	super._do_chase(delta)
	attack_range = reach


func _clear_shot(point: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position - Vector2(0, 56),
		point - Vector2(0, 56), Combat.LAYER_WORLD)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _warning_line() -> void:
	_preview = Line2D.new()
	_preview.width = 4.0
	_preview.default_color = Color("#eaa47796")
	var start := Vector2(0, -56)
	_preview.points = PackedVector2Array([start, start + _aim * (attack_range + 45)])
	_preview.z_index = 5
	add_child(_preview)


func _show_combat_pose() -> void:
	super._show_combat_pose()
	if is_instance_valid(_preview) and state != S.WINDUP:
		_preview.queue_free()
		_preview = null


func _start_strike() -> void:
	_set_tint(0.0)
	state = S.ATTACK
	_hit_done = true
	_cd = attack_cooldown
	velocity = Vector2.ZERO
	play_anim("attack", true)
	var arrow := Projectile.new()
	arrow.source = self
	arrow.team = 1
	arrow.speed = 785
	arrow.damage = attack_damage
	Game.level.add_fx(arrow)
	arrow.setup(global_position - Vector2(0, 56) + _aim * 45, _aim, ARROW, Color("#efc8a4"), .64)
	Audio.sfx_at("swing", global_position, -7)
