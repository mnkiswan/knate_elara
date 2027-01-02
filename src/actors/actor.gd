class_name Actor
extends CharacterBody2D
## Base for every living thing: health, 4-direction animation, knockback,
## hit-flash, i-frames, shadow, death dissolve and scripted (cutscene) movement.

signal died(actor: Actor)
signal hp_changed(hp: int, max_hp: int)
signal damaged(amount: int)
signal arrived

enum Team { PLAYER, ENEMY, NEUTRAL }

const ACTOR_SHADER := preload("res://shaders/actor.gdshader")

@export var display_name := ""
@export var team: Team = Team.ENEMY
@export var max_hp := 10
@export var move_speed := 330.0
@export var accel := 3000.0
@export var friction := 2600.0
@export var body_height := 140.0
@export var hurt_radius := 42.0
@export var knockback_resist := 0.0
@export var invulnerable := false
@export var shadow_size := Vector2(84, 26)
@export var hit_sfx := "hit_flesh"
@export var hurt_iframes := 0.0

var hp := 10
var facing := Vector2.DOWN
var dir_name := "down"
var knock := Vector2.ZERO
var iframes := 0.0
var blink_on_hit := true
var _hurt_blink := false
var stun := 0.0
var dead := false
var scripted := false          ## true while a cutscene drives this actor
var move_input := Vector2.ZERO ## desired direction (0..1 length)
var sprite: AnimatedSprite2D
var hurtbox: Area2D
var shadow: Sprite2D
var mat: ShaderMaterial
var _walk_target = null
var _walk_speed := 0.0
var _walk_stuck := 0.0
var _walk_last := Vector2.ZERO
var _flash_tween: Tween
var _interp_last := Vector2.INF


func _ready() -> void:
	hp = max_hp
	sprite = get_node_or_null("Sprite") as AnimatedSprite2D
	if sprite:
		mat = ShaderMaterial.new()
		mat.shader = ACTOR_SHADER
		mat.set_shader_parameter("noise_tex", FX.noise_tex())
		sprite.material = mat
		if display_name in ["Knate", "Elara"]:
			sprite.add_child(preload("res://src/fx/hero_blend.gd").new())
	_make_shadow()
	_make_hurtbox()
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group("actors")
	add_to_group("player_team" if team == Team.PLAYER else ("enemies" if team == Team.ENEMY else "neutral"))
	_setup_collision()
	play_anim("idle")


func _setup_collision() -> void:
	match team:
		Team.PLAYER:
			collision_layer = Combat.LAYER_PLAYER
			collision_mask = Combat.LAYER_WORLD | Combat.LAYER_BLOCK
		Team.ENEMY:
			collision_layer = Combat.LAYER_ENEMY
			collision_mask = Combat.LAYER_WORLD | Combat.LAYER_BLOCK
		_:
			collision_layer = Combat.LAYER_ALLY
			collision_mask = Combat.LAYER_WORLD


func _make_shadow() -> void:
	if shadow_size == Vector2.ZERO:
		return
	shadow = Sprite2D.new()
	shadow.texture = FX.soft_tex()
	shadow.modulate = Color(0.05, 0.0, 0.08, 0.42)
	shadow.scale = shadow_size / 64.0 * Vector2(1.25, 1.25)
	shadow.show_behind_parent = true
	shadow.z_index = -1
	add_child(shadow)
	move_child(shadow, 0)


func _make_hurtbox() -> void:
	if team == Team.NEUTRAL:
		return
	hurtbox = Area2D.new()
	hurtbox.name = "Hurtbox"
	hurtbox.monitoring = false
	hurtbox.monitorable = true
	hurtbox.collision_layer = Combat.LAYER_PLAYER_HURT if team == Team.PLAYER else Combat.LAYER_ENEMY_HURT
	hurtbox.collision_mask = 0
	hurtbox.set_meta("actor", self)
	var cs := CollisionShape2D.new()
	var shape := CapsuleShape2D.new()
	shape.radius = hurt_radius
	shape.height = maxf(body_height * 0.75, hurt_radius * 2.0)
	cs.shape = shape
	cs.position = Vector2(0, -body_height * 0.45)
	hurtbox.add_child(cs)
	add_child(hurtbox)


# ------------------------------------------------------------------ loop
func _physics_process(delta: float) -> void:
	# A jump far bigger than any dash is a teleport (spawn, cutscene placement):
	# snap instead of letting physics interpolation smear across the screen.
	if _interp_last.distance_squared_to(global_position) > 240.0 * 240.0:
		reset_physics_interpolation()
	_interp_last = global_position
	if iframes > 0.0:
		iframes -= delta
		if _hurt_blink and sprite:
			sprite.visible = iframes <= 0.0 or int(iframes * 20.0) % 2 == 0
			_hurt_blink = iframes > 0.0
	if stun > 0.0:
		stun -= delta
	knock = knock.move_toward(Vector2.ZERO, 2600.0 * delta)
	if dead:
		velocity = knock
		move_and_slide()
		return
	if _walk_target != null:
		_scripted_walk(delta)
	elif not scripted:
		_tick(delta)
	else:
		move_input = Vector2.ZERO
		_apply_movement(delta, move_speed)
	_update_shadow()


## Override in subclasses: decide move_input / actions for this frame.
func _tick(delta: float) -> void:
	_apply_movement(delta, move_speed)


# Set by ArrivalWind for the two leads only. Never push an idle actor.
var wind_load := 0.0
var wind_guard := 0.0
var _shielding := false


# One reversible gesture for standing, stepping and turning.
func update_wind_guard(gust: float, delta: float) -> void:
	var elf := display_name == "Elara"
	if gust >= (0.34 if elf else 0.39):
		_shielding = true
	elif gust < 0.30:
		_shielding = false
	var duration := (0.52 if elf else 0.56) if _shielding else (0.64 if elf else 0.68)
	wind_guard = move_toward(wind_guard, float(_shielding), delta / duration)


func stride_scale(direction: Vector2) -> float:
	if wind_load <= 0.0 or direction.is_zero_approx():
		return 1.0
	var along := direction.normalized().dot(Vector2(1, 0.16).normalized())
	return 1.0 - wind_load * (0.12 - 0.09 * along)


func _apply_movement(delta: float, speed: float) -> void:
	var target_v := move_input * speed
	if move_input != Vector2.ZERO:
		velocity = velocity.move_toward(target_v, accel * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	var base := velocity
	velocity = base + knock
	move_and_slide()
	velocity = base


func _update_shadow() -> void:
	pass


# ------------------------------------------------------------ animation
func set_facing(v: Vector2) -> void:
	if v.length() < 0.05:
		return
	facing = v.normalized()
	dir_name = Combat.dir_name(v)


func has_anim(n: String) -> bool:
	return sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(n)


const WALK_PACE := 0.52
var walking := false


func _stride_clip(clip: String) -> bool:
	return clip.begins_with("walk_") or clip.begins_with("run_")


func _play_stride(pace: float) -> void:
	# Separate thresholds keep a stick near the changeover from flickering.
	walking = pace <= (0.76 if walking else 0.68) and has_anim("walk_" + dir_name)
	if walking:
		play_anim("walk", false, clampf(pace / WALK_PACE, 0.45, 1.35))
	else:
		play_anim("run", false, clampf(pace, 0.6, 1.3))


## Plays `<base>_<dir>` with sensible fallbacks (mirroring, down-facing, bare).
func play_anim(base: String, restart := false, speed := 1.0) -> String:
	if sprite == null or sprite.sprite_frames == null:
		return ""
	if wind_guard > 0.0 and base in ["idle", "run", "walk"] and not scripted and _walk_target == null and not Director.busy:
		if base == "walk" and has_anim("run_gust_" + dir_name):
			base = "run"
			speed *= 0.75
		if wind_guard < 1.0 and has_anim(base + "_raise_" + dir_name):
			var pose := base + "_raise_" + dir_name
			sprite.flip_h = false
			if sprite.animation != pose:
				sprite.animation = pose
				sprite.pause()
			sprite.frame = mini(3, int(wind_guard * 4.0))
			return pose
		if has_anim(base + "_gust_" + dir_name):
			base += "_gust"
	var n := base + "_" + dir_name
	var flip := false
	if not has_anim(n):
		var mirror := {"left": "right", "right": "left"}
		if mirror.has(dir_name) and has_anim(base + "_" + mirror[dir_name]):
			n = base + "_" + mirror[dir_name]
			flip = true
		elif has_anim(base + "_right") and not has_anim(base + "_down"):
			n = base + "_right"
			flip = facing.x < 0.0
		elif has_anim(base + "_down"):
			n = base + "_down"
		elif has_anim(base):
			n = base
		else:
			return ""
	sprite.flip_h = flip
	sprite.speed_scale = speed
	if sprite.animation != n or restart or not sprite.is_playing():
		var keep_stride := not restart and _stride_clip(n) and _stride_clip(sprite.animation) \
				and not sprite.animation.begins_with("run_raise_") and sprite.animation != n \
				and display_name in ["Knate", "Elara"]
		var step := sprite.frame
		var progress := sprite.frame_progress
		sprite.play(n)
		if keep_stride:
			sprite.set_frame_and_progress(step, progress)
		if restart:
			sprite.frame = 0
	return n


# ---------------------------------------------------------------- damage
func take_hit(hit: Combat.Hit) -> bool:
	if dead or invulnerable or iframes > 0.0:
		return false
	hp = maxi(0, hp - hit.damage)
	hp_changed.emit(hp, max_hp)
	damaged.emit(hit.damage)
	knock = hit.direction * hit.knockback * (1.0 - knockback_resist)
	stun = hit.stun * (1.0 - knockback_resist * 0.7)
	if hurt_iframes > 0.0:
		iframes = hurt_iframes
		_hurt_blink = blink_on_hit and team == Team.PLAYER
	if self is Player:
		flash(Color.WHITE, 0.075, 0.42)
	else:
		flash(Color.WHITE, 0.16)
	var center := global_position + Vector2(0, -body_height * 0.5)
	if is_instance_valid(hurtbox):
		center += hurtbox.position
	FX.hit_spark(center + hit.direction * 10.0, Color(1.0, 0.85, 0.55) if team == Team.ENEMY else Color(1.0, 0.4, 0.4), hit.heavy)
	var number_offset := Vector2(0,-body_height*0.45)
	if team == Team.ENEMY and Game.current_level_id == "prologue":
		number_offset += Vector2(signf(hit.direction.x)*38.0,-float(get_instance_id()%3)*18.0)
	FX.damage_number(center + number_offset, hit.damage,
		Color(1.0, 0.92, 0.55) if team == Team.ENEMY else Color(1.0, 0.45, 0.45), hit.heavy)
	if not hit_sfx.is_empty():
		Audio.sfx_at(hit_sfx, global_position)
	if hit.source and hit.source.get("team") == Team.PLAYER:
		Game.add_necro(6.0 if not hit.heavy else 10.0)
	_on_hurt(hit)
	if hp <= 0:
		die()
	return true


func _on_hurt(_hit: Combat.Hit) -> void:
	pass


func heal(amount: int) -> void:
	hp = mini(max_hp, hp + amount)
	hp_changed.emit(hp, max_hp)
	flash(Color(0.5, 1.0, 0.6), 0.3)


func flash(color: Color, time := 0.15, strength := 1.0) -> void:
	if mat == null:
		return
	mat.set_shader_parameter("flash_color", color)
	if _flash_tween:
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("flash", v), Settings.flash_strength * strength, 0.0, time)


func die() -> void:
	if dead:
		return
	dead = true
	collision_layer = 0
	collision_mask = 0
	if hurtbox:
		hurtbox.set_deferred("monitorable", false)
	died.emit(self)
	# A scene may replace the actor with its own collapse during the signal.
	if not is_queued_for_deletion():
		_on_death()


## Default death: white flash → dissolve with rising soul particles.
func _on_death() -> void:
	Audio.sfx_at("enemy_die", global_position)
	FX.soul(global_position + Vector2(0, -body_height * 0.5))
	FX.smoke(global_position, Color(0.35, 0.3, 0.45, 0.6), 12, 0.7)
	if has_anim("death_" + dir_name) or has_anim("death_right"):
		play_anim("death")
		var hold := 0.55
		if self is Snake:
			var frames := sprite.sprite_frames
			hold = frames.get_frame_count(sprite.animation) / frames.get_animation_speed(sprite.animation) + 0.22
		await get_tree().create_timer(hold, false).timeout
	if mat:
		mat.set_shader_parameter("edge_color", Color(1.0, 0.75, 0.4))
		var t := create_tween()
		t.tween_method(func(v: float) -> void: mat.set_shader_parameter("dissolve", v), 0.0, 1.0, 0.7)
		await t.finished
	queue_free()


# --------------------------------------------------------- cutscene API
## Walk to a world position (used by the Director). Await `arrived`.
func walk_to(pos: Vector2, speed := -1.0) -> void:
	_walk_target = pos
	_walk_speed = speed if speed > 0.0 else move_speed * 0.7
	_walk_stuck = 0.0
	_walk_last = global_position
	await arrived


## Walk through a list of points in order.
func walk_path(points: Array, speed := -1.0) -> void:
	for p in points:
		await walk_to(p, speed)


func _scripted_walk(delta: float) -> void:
	var to: Vector2 = _walk_target - global_position
	if to.length() < 8.0:
		_walk_target = null
		if _walk_stuck > 0.8:
			_setup_collision()
		_walk_stuck = 0.0
		velocity = Vector2.ZERO
		play_anim("idle")
		arrived.emit()
		return
	set_facing(to)
	velocity = to.normalized() * minf(_walk_speed, to.length() / delta)
	move_and_slide()
	# Never soft-lock a cutscene: if blocked for a second, glide through.
	if global_position.distance_to(_walk_last) < 1.0:
		_walk_stuck += delta
		if _walk_stuck > 0.8:
			collision_mask = 0
	else:
		_walk_stuck = 0.0
	_walk_last = global_position
	if _walk_speed <= move_speed * 0.76 and has_anim("walk_" + dir_name):
		play_anim("walk", false, clampf(_walk_speed / (move_speed * WALK_PACE), 0.45, 1.35))
	else:
		play_anim("run", false, clampf(_walk_speed / move_speed, 0.6, 1.3))


func face(target) -> void:
	if target is Node2D:
		set_facing((target as Node2D).global_position - global_position)
	elif target is Vector2:
		set_facing(target)
	play_anim("idle")
