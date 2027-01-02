class_name Companion
extends Actor
## Elara guides Knate. Other companions and summons use the trail.
const Guide := preload("res://src/actors/elara_guide.gd")
var guide: Guide

@export var follow_distance := 110.0
@export var fights := true
@export var attack_damage := 2
@export var attack_range := 120.0
@export var attack_cooldown := 0.9
@export var engage_range := 420.0
@export var lifetime := 0.0         ## > 0 → temporary summon

var leader: Node2D = null
var _trail: Array[Vector2] = []
var _target: Node2D = null
var _atk_cd := 0.0
var _attacking := false
var _hit_done := false
var _life := 0.0


func _ready() -> void:
	team = Team.PLAYER
	invulnerable = lifetime <= 0.0
	super._ready()
	collision_layer = Combat.LAYER_ALLY
	collision_mask = Combat.LAYER_WORLD
	if sprite:
		sprite.animation_finished.connect(_on_anim_done)
		sprite.frame_changed.connect(_on_frame)
	_life = lifetime
	if lifetime <= 0 and display_name == "Elara":
		guide = Guide.new()
		add_child(guide)
		guide.install_gestures(sprite)


func _tick(delta: float) -> void:
	if leader == null or not is_instance_valid(leader):
		leader = Game.player as Node2D
		if leader == null or leader == self:
			move_input = Vector2.ZERO
			_apply_movement(delta, move_speed)
			play_anim("idle")
			return
	if lifetime > 0.0:
		_life -= delta
		if _life <= 0.0:
			vanish()
			return
	_atk_cd = maxf(0.0, _atk_cd - delta)
	if not guide: _record_trail()
	if _attacking:
		velocity = velocity.move_toward(Vector2.ZERO, 2000.0 * delta)
		move_and_slide()
		return
	# Teleport if hopelessly far (e.g. after a scene edge or knockback)
	if not guide and global_position.distance_to(leader.global_position) > 1100.0:
		global_position = leader.global_position + Vector2(-60, 20)
		_trail.clear()
	if fights:
		_target = Combat.nearest_enemy_of(self, engage_range)
		if _target and _target.global_position.distance_to(leader.global_position) > engage_range * 1.6:
			_target = null
	if _target:
		var to := _target.global_position - global_position
		set_facing(to)
		var has_attack := has_anim("attack_down") or has_anim("attack_right") or has_anim("attack1_down")
		if has_attack and _atk_cd <= 0.0 and to.length() < attack_range:
			_attack()
			return
		move_input = to.normalized() if to.length() > attack_range * 0.7 else Vector2.ZERO
	else:
		if guide and leader is CharacterBody2D:
			move_input = Vector2.ZERO if Director.busy or Game.transitioning or UI.menu_open() else guide.drive(leader, delta)
		else:
			move_input = _follow_input()
		if not guide and leader is Player and leader.walking and has_anim("walk_down") \
				and global_position.distance_to(leader.global_position) <= follow_distance * 2.5:
			move_input *= clampf(leader.move_input.length() * leader.move_speed / move_speed, 0.12, 0.67)
	if move_input != Vector2.ZERO:
		set_facing(move_input)
		_play_stride(move_input.length() * stride_scale(move_input) if _target == null else 1.0)
	else:
		if leader:
			var to_l := leader.global_position - global_position
			if to_l.length() > 10.0 and _target == null:
				set_facing(to_l)
		play_anim(guide.stance() if guide and not Director.busy and not Game.transitioning else "idle")
	var spd := move_speed * (1.25 if global_position.distance_to(leader.global_position) > follow_distance * 2.5 else 1.0)
	if _target == null:
		if guide:
			spd = move_speed * (1.22 if leader.velocity.length() > 230 else 0.88)
		spd *= stride_scale(move_input)
	_apply_movement(delta, spd)


func _record_trail() -> void:
	var p := leader.global_position
	if _trail.is_empty() or _trail[-1].distance_to(p) > 14.0:
		_trail.append(p)
		if _trail.size() > 200:
			_trail.pop_front()


func _follow_input() -> Vector2:
	var d := global_position.distance_to(leader.global_position)
	if d < follow_distance:
		return Vector2.ZERO
	# Find the oldest breadcrumb that is still "ahead" of us and far enough from leader.
	while _trail.size() > 1 and _trail[0].distance_to(global_position) < 24.0:
		_trail.pop_front()
	var goal := leader.global_position
	for p in _trail:
		if p.distance_to(leader.global_position) > follow_distance * 0.8:
			goal = p
			break
	var v := goal - global_position
	return v.normalized() if v.length() > 6.0 else Vector2.ZERO


func _attack() -> void:
	_attacking = true
	_hit_done = false
	_atk_cd = attack_cooldown
	var n := play_anim("attack", true)
	if n == "":
		n = play_anim("attack1", true)
	Audio.sfx_at("swing", global_position, -6.0)


func _on_frame() -> void:
	if _attacking and not _hit_done and sprite.frame >= maxi(1, sprite.sprite_frames.get_frame_count(sprite.animation) / 2):
		_hit_done = true
		var center := global_position + Vector2(0, -body_height * 0.4) + facing * attack_range * 0.55
		var hits := Combat.strike(self, center, 95.0, attack_damage, 320.0)
		if not hits.is_empty():
			Audio.sfx_at("hit", global_position, -4.0)


func _on_anim_done() -> void:
	if _attacking:
		_attacking = false


## Forget the breadcrumb trail (call after teleporting the party).
func reset_trail() -> void:
	_trail.clear()
	if guide: guide.reset()


func vanish() -> void:
	if dead:
		return
	dead = true
	collision_layer = 0
	FX.smoke(global_position, Color(0.5, 0.2, 0.9, 0.9), 24)
	Audio.sfx_at("unsummon", global_position)
	if mat:
		var t := create_tween()
		t.tween_method(func(v: float) -> void: mat.set_shader_parameter("dissolve", v), 0.0, 1.0, 0.5)
		await t.finished
	queue_free()
