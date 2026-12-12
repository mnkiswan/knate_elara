class_name SnakeSpeed
extends Snake
## Dart Viper (yellow): fast and fragile. It circles you at a distance, then
## marks a straight lane on the ground and dashes down it, biting anything in
## the way. A dash into a wall, or a long one, leaves it dizzy for a moment:
## that's the time to hit it.

@export var orbit_range := 320.0
@export var dash_speed := 1500.0
@export var dash_length := 640.0
@export var dizzy_time := 0.9

var _dash_dir := Vector2.RIGHT
var _dash_left := 0.0
var _dashing := false
var _dash_hits: Array = []
var _ghost_t := 0.0
var _lane: Line2D


func _do_chase(delta: float) -> void:
	if target == null or not is_instance_valid(target) or target.get("dead"):
		target = Combat.nearest_enemy_of(self, aggro_range * 1.6)
		if target == null:
			state = S.IDLE
			return
	var to := target.global_position - global_position
	var dist := to.length()
	set_facing(to)
	var desired: Vector2
	if dist > orbit_range * 1.15:
		desired = to.normalized()
	elif dist < orbit_range * 0.75:
		desired = -to.normalized() * 0.8 + to.normalized().orthogonal() * _strafe * 0.6
	else:
		desired = to.normalized().orthogonal() * _strafe
	desired += _separation() * 0.8
	move_input = desired.limit_length(1.0)
	play_anim("run", false, 1.4)
	_apply_movement(delta, move_speed)
	if get_slide_collision_count() > 0 and randf() < 0.05:
		_strafe = -_strafe
	if _cd <= 0.0 and dist < orbit_range * 1.5 and Combat.clear_world_path(self, global_position, target.global_position):
		_begin_windup(to)


func _begin_windup(to: Vector2) -> void:
	state = S.WINDUP
	_t = windup_time
	_dash_dir = to.normalized()
	set_facing(_dash_dir)
	play_anim("idle")
	_set_tint(1.0)
	# The lane it will run down: a fair, readable warning.
	_clear_lane()
	_lane = Line2D.new()
	_lane.width = 54.0
	_lane.default_color = Color(1.0, 0.85, 0.25, 0.0)
	_lane.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_lane.end_cap_mode = Line2D.LINE_CAP_ROUND
	_lane.z_index = -5
	_lane.points = PackedVector2Array([global_position, global_position + _dash_dir * dash_length])
	Game.level.add_fx(_lane)
	var tw := _lane.create_tween()
	tw.tween_property(_lane, "default_color:a", 0.45, windup_time * 0.8)
	Audio.sfx_at("snake_hiss", global_position, -4.0)


func _clear_lane() -> void:
	if is_instance_valid(_lane):
		var l := _lane
		var tw := l.create_tween()
		tw.tween_property(l, "default_color:a", 0.0, 0.2)
		tw.tween_callback(l.queue_free)
	_lane = null


func _start_strike() -> void:
	_set_tint(0.0)
	state = S.ATTACK
	_hit_done = true
	_dashing = true
	_dash_hits.clear()
	_dash_left = dash_length / dash_speed
	set_facing(_dash_dir)
	velocity = _dash_dir * dash_speed
	play_anim("attack", true, 1.6)
	Audio.sfx_at("dash", global_position, -2.0)


func _tick(delta: float) -> void:
	if _dashing and not dead:
		_dash(delta)
		return
	super._tick(delta)
	if state != S.WINDUP and is_instance_valid(_lane):
		_clear_lane()   # interrupted (stunned, cutscene): drop the warning


func _dash(delta: float) -> void:
	_dash_left -= delta
	velocity = _dash_dir * dash_speed
	var base := velocity
	velocity = base + knock
	move_and_slide()
	velocity = base
	_ghost_t -= delta
	if _ghost_t <= 0.0 and sprite:
		_ghost_t = 0.035
		FX.ghost(sprite, Color(1.0, 0.85, 0.3, 0.5), 0.25)
	var hits := Combat.strike(self, global_position + Vector2(0, -body_height * 0.35), 62.0, attack_damage, 460.0, false, _dash_hits)
	if not hits.is_empty():
		_dash_hits.append_array(hits)
		Audio.sfx_at("bite", global_position, -3.0)
	if _dash_left <= 0.0 or get_slide_collision_count() > 0:
		_end_dash(get_slide_collision_count() > 0)


func _end_dash(bonked: bool) -> void:
	_dashing = false
	_clear_lane()
	velocity = _dash_dir * dash_speed * 0.15
	state = S.RECOVER
	_t = dizzy_time * (1.5 if bonked else 1.0)
	_cd = attack_cooldown * randf_range(0.8, 1.3)
	_strafe = -_strafe if randf() < 0.5 else _strafe
	FX.emote(self, "@", body_height + 10.0, Color(1.0, 0.9, 0.4))
	if bonked:
		FX.dust(global_position, Color(0.8, 0.75, 0.6, 0.7), 10)
		Audio.sfx_at("thud", global_position, -4.0)


func _on_anim_done() -> void:
	if _dashing:
		return
	super._on_anim_done()


func _on_death() -> void:
	_dashing = false
	_clear_lane()
	await super._on_death()
