class_name Enemy
extends Actor
## Data-driven melee enemy: wander → notice → chase → telegraph → strike →
## recover. Telegraphs are readable (red tint + "!" on first notice) so fights
## feel fair. Optional ambush mode hides it in the grass until you get close.

signal engaged

enum S { IDLE, WANDER, CHASE, WINDUP, ATTACK, RECOVER, EMERGE }

@export var aggro_range := 520.0
@export var attack_range := 120.0
@export var attack_damage := 1
@export var windup_time := 0.38
@export var recover_time := 0.55
@export var attack_cooldown := 1.1
@export var lunge_speed := 420.0
@export var strike_radius := 90.0
@export var strike_reach := 70.0
@export var ambush := false
@export var ambush_range := 300.0
@export var drop_heart_chance := 0.22
@export var wander_radius := 220.0
@export var attack_sfx := "enemy_swing"

var state := S.IDLE
var target: Node2D = null
var chase_waypoints: Array[Vector2] = []
# Optional escort encounter: a protected objective, an interceptor, and room bypass points.
var guard_objective: Actor
var guard_interceptor: Player
var guard_prefers_player := false
var guard_ritual_side := 1.0
var _guard_routed_for: Actor
var guard_bypass: Array[Vector2] = []
var _guard_anger := 0.0
var _guard_route_t := 0.0
var _guard_warning: Node2D
var home := Vector2.ZERO
var hidden_ambush := false
var _t := 0.0
var _cd := 0.0
var _wander_to := Vector2.ZERO
var _noticed := false
var _hit_done := false
var _strafe := 1.0


func _ready() -> void:
	team = Team.ENEMY
	super._ready()
	home = global_position
	_cd = randf_range(0.2, 0.8)
	_strafe = 1.0 if randf() < 0.5 else -1.0
	if sprite:
		sprite.frame_changed.connect(_on_frame)
		sprite.animation_finished.connect(_on_anim_done)
	if ambush:
		_hide()


func _hide() -> void:
	hidden_ambush = true
	state = S.IDLE
	visible = false
	if hurtbox:
		hurtbox.monitorable = false
	collision_layer = 0


func _emerge() -> void:
	hidden_ambush = false
	state = S.EMERGE
	visible = true
	collision_layer = Combat.LAYER_ENEMY
	if hurtbox:
		hurtbox.monitorable = true
	scale = Vector2(0.3, 0.3)
	FX.dust(global_position, Color(0.45, 0.65, 0.3, 0.8), 14)
	Audio.sfx_at("snake_hiss", global_position)
	var t := create_tween()
	t.tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void:
		state = S.CHASE
		_notice())


func _notice() -> void:
	if _noticed:
		return
	_noticed = true
	FX.emote(self, "!", body_height + 10.0, Color(1.0, 0.35, 0.3))
	engaged.emit()


func _tick(delta: float) -> void:
	_cd = maxf(0.0, _cd - delta)
	_guard_anger = maxf(0.0, _guard_anger - delta)
	_guard_route_t -= delta
	_t -= delta
	if hidden_ambush:
		var p := Combat.nearest_enemy_of(self, ambush_range)
		if p and not Director.busy:
			_emerge()
		return
	if Director.busy and state != S.EMERGE:
		move_input = Vector2.ZERO
		_apply_movement(delta, move_speed)
		play_anim("idle")
		return
	if stun > 0.0 and state in [S.WINDUP, S.CHASE, S.WANDER]:
		_set_tint(0.0)
		state = S.RECOVER
		_t = maxf(_t, stun)
	match state:
		S.IDLE, S.WANDER:
			_do_idle(delta)
		S.CHASE:
			_do_chase(delta)
		S.WINDUP:
			move_input = Vector2.ZERO
			_apply_movement(delta, move_speed)
			if _t <= 0.0:
				_start_strike()
		S.ATTACK:
			velocity = velocity.move_toward(Vector2.ZERO, 1500.0 * delta)
			var b := velocity
			velocity = b + knock
			move_and_slide()
			velocity = b
		S.RECOVER:
			move_input = Vector2.ZERO
			_apply_movement(delta, move_speed)
			if not is_instance_valid(guard_interceptor) or not sprite or not sprite.animation.begins_with("hurt"):
				play_anim("idle")
			if _t <= 0.0:
				state = S.CHASE
		S.EMERGE:
			pass


func _do_idle(delta: float) -> void:
	target = Combat.nearest_enemy_of(self, aggro_range)
	if target:
		state = S.CHASE
		_notice()
		return
	if _t <= 0.0:
		if state == S.IDLE and wander_radius > 0.0:
			state = S.WANDER
			_wander_to = home + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * wander_radius
			_t = randf_range(1.5, 3.0)
		else:
			state = S.IDLE
			_t = randf_range(1.0, 2.5)
	if state == S.WANDER and global_position.distance_to(_wander_to) > 12.0:
		move_input = (_wander_to - global_position).normalized() * 0.45
		set_facing(move_input)
		play_anim("run", false, 0.7)
	else:
		move_input = Vector2.ZERO
		play_anim("idle")
	_apply_movement(delta, move_speed)


func _do_chase(delta: float) -> void:
	if is_instance_valid(guard_interceptor):
		_update_guard_target()
	if target == null or not is_instance_valid(target) or target.get("dead"):
		target = Combat.nearest_enemy_of(self, aggro_range * 1.6)
		if target == null:
			state = S.IDLE
			return
	while not chase_waypoints.is_empty() and global_position.distance_to(chase_waypoints[0]) < 34.0:
		chase_waypoints.pop_front()
	if not chase_waypoints.is_empty():
		var travel := (chase_waypoints[0] - global_position).normalized()
		set_facing(travel)
		move_input = (travel + _separation() * 0.22).limit_length(1.0)
		play_anim("run")
		_apply_movement(delta, move_speed)
		return
	var to := target.global_position - global_position
	var dist := to.length()
	if global_position.distance_to(home) > 1600.0 and dist > aggro_range:
		target = null
		state = S.WANDER
		_wander_to = home
		return
	set_facing(to)
	var can_reach := not is_instance_valid(guard_interceptor) or Combat.clear_world_path(self, global_position, target.global_position)
	if dist <= attack_range and _cd <= 0.0 and can_reach:
		state = S.WINDUP
		_t = windup_time
		play_anim("idle")
		_set_tint(1.0)
		if is_instance_valid(guard_interceptor):
			_clear_guard_warning()
			_guard_warning = FX.telegraph(global_position + facing * 114.0, strike_radius, windup_time + 0.23,
				Color(1.0, 0.31, 0.14, 0.65))
			_guard_warning.z_index = 12
		return
	var desired := to.normalized()
	if dist <= attack_range:
		# Circle the target while waiting for cooldown — looks alive, stays fair.
		desired = desired.orthogonal() * _strafe * 0.55 - desired * 0.15
	desired += _separation() * 0.8
	move_input = desired.limit_length(1.0)
	play_anim("run")
	_apply_movement(delta, move_speed)


func _update_guard_target() -> void:
	var chosen: Actor = guard_objective
	var player_dist := global_position.distance_to(guard_interceptor.global_position)
	var objective_dist := INF
	if is_instance_valid(guard_objective) and not guard_objective.dead:
		objective_dist = global_position.distance_to(guard_objective.global_position)
	if not guard_interceptor.dead:
		# Stay committed for a few seconds after an interception. Near the player,
		# turn to fight rather than run through them; keep one role on the ritual.
		var intercept_range := 220.0 if target == guard_interceptor else 145.0
		if _guard_anger > 0.0 or objective_dist == INF or guard_prefers_player or (
				player_dist <= intercept_range and player_dist < objective_dist + 30.0
				and Combat.clear_world_path(self, global_position, guard_interceptor.global_position)):
			chosen = guard_interceptor
	if not is_instance_valid(chosen) or chosen.dead:
		return
	if chosen != target:
		target = chosen
		_guard_route_t = 0.0
	if chosen == guard_objective:
		# Take a full lap around the solid base before turning in toward Aldric.
		# A clear center ray alone can still clip the stone with the guard's feet.
		if _guard_routed_for != chosen:
			chase_waypoints.clear()
			if global_position.y > chosen.global_position.y - 15.0:
				var index := 0 if guard_ritual_side < 0.0 else 2
				if global_position.y > guard_bypass[index].y - 50.0:
					chase_waypoints.append(guard_bypass[index])
				chase_waypoints.append(guard_bypass[index + 1])
		_guard_route_t = 0.0
	elif _guard_route_t <= 0.0 or _guard_routed_for != chosen:
		_guard_route_t = 0.24
		_route_guard(chosen.global_position)
	_guard_routed_for = chosen


func _route_guard(goal: Vector2) -> void:
	chase_waypoints.clear()
	if _guard_path_clear(global_position, goal):
		return
	# Four room-authored bypass points; choose the cheapest clear one/two-corner path.
	var best := INF
	for a in guard_bypass:
		if not _guard_path_clear(global_position, a):
			continue
		var first := global_position.distance_to(a)
		if _guard_path_clear(a, goal):
			var direct := first + a.distance_to(goal)
			if direct < best:
				best = direct
				chase_waypoints.assign([a])
		for b in guard_bypass:
			if a == b or not _guard_path_clear(a, b) or not _guard_path_clear(b, goal):
				continue
			var path_length := first + a.distance_to(b) + b.distance_to(goal)
			if path_length < best:
				best = path_length
				chase_waypoints.assign([a, b])


func _guard_path_clear(from: Vector2, to: Vector2) -> bool:
	var side := (to - from).normalized().orthogonal() * 33.0
	var feet := Vector2(0.0, -6.0)
	return Combat.clear_world_path(self, from + feet, to + feet) \
		and Combat.clear_world_path(self, from + feet + side, to + feet + side * 0.4) \
		and Combat.clear_world_path(self, from + feet - side, to + feet - side * 0.4)


func _clear_guard_warning() -> void:
	if is_instance_valid(_guard_warning):
		_guard_warning.queue_free()
	_guard_warning = null


func _separation() -> Vector2:
	var push := Vector2.ZERO
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self or not is_instance_valid(e):
			continue
		var d := global_position - (e as Node2D).global_position
		var l := d.length()
		if l > 0.1 and l < 110.0:
			push += d / l * (1.0 - l / 110.0)
	return push


func _set_tint(v: float) -> void:
	if mat:
		mat.set_shader_parameter("tint_color", Color(1.6, 0.45, 0.4))
		mat.set_shader_parameter("tint", v * 0.85)


func _start_strike() -> void:
	_set_tint(0.0)
	state = S.ATTACK
	_hit_done = false
	# The escort guards commit to the direction shown in their warning.
	if not is_instance_valid(guard_interceptor) and is_instance_valid(target):
		set_facing(target.global_position - global_position)
	velocity = facing * lunge_speed
	if play_anim("attack", true) == "":
		# No attack animation: do an immediate lunge-hit.
		_do_strike()
		state = S.RECOVER
		_t = recover_time
	Audio.sfx_at(attack_sfx, global_position, -3.0)


func _on_frame() -> void:
	if state == S.ATTACK and not _hit_done:
		var n := sprite.sprite_frames.get_frame_count(sprite.animation)
		if sprite.frame >= clampi(int(n * 0.45), 1, n - 1):
			_do_strike()


func _do_strike() -> void:
	_hit_done = true
	var center := global_position + Vector2(0, -body_height * 0.35) + facing * strike_reach
	_clear_guard_warning()
	var hits := Combat.strike(self, center, strike_radius, attack_damage, 420.0, false, [],
		is_instance_valid(guard_interceptor))
	if not hits.is_empty():
		Audio.sfx_at("hit", global_position, -4.0)


func _on_anim_done() -> void:
	if state == S.ATTACK:
		state = S.RECOVER
		_t = recover_time
		_cd = attack_cooldown * randf_range(0.8, 1.3)
		if randf() < 0.3:
			_strafe = -_strafe


func _on_hurt(hit: Combat.Hit) -> void:
	if is_instance_valid(guard_interceptor) and hit.source == guard_interceptor:
		_guard_anger = 4.0
		target = guard_interceptor
		_guard_route_t = 0.0
		chase_waypoints.clear()
		_clear_guard_warning()
		_set_tint(0.0)
		state = S.RECOVER
		_t = maxf(stun, 0.30 if hit.heavy else 0.19)
		_cd = maxf(_cd, 0.28)
		velocity = Vector2.ZERO
		play_anim("hurt", true)
		return
	if state == S.IDLE or state == S.WANDER:
		target = hit.source as Node2D
		state = S.CHASE
		_notice()


func _on_death() -> void:
	_clear_guard_warning()
	if randf() < drop_heart_chance:
		var h: PackedScene = load("res://scenes/world/heart_pickup.tscn")
		var p := h.instantiate()
		# A killing projectile can be inside area_entered. Wait for physics to finish.
		Game.level.add_actor.call_deferred(p, global_position)
	await super._on_death()
