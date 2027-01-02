class_name Snake
extends Enemy
## Base for the five Heartwood snakes (Thicket Viper and its cousins).
## Adds what every snake shares on top of Enemy: a flinch animation when hit,
## left/right art chosen by facing, and an optional quick second bite.
##
##   basic   (green)  snake.gd          lunge bite, sometimes bites twice
##   ambush  (red)    snake_ambush.gd   burrows, erupts under you, leaps
##   speed   (yellow) snake_speed.gd    circles you, then dashes along a lane
##   tank    (blue)   snake_tank.gd     slow; head-slam with a shockwave
##   spitter (pink)   enemy_spitter.gd  keeps away, spits venom that pools

@export var combo_chance := 0.0   ## chance to follow a bite with a quick second one
@export var flinch_time := 0.28

var _flinch := 0.0
var _combo_used := false
var wild := false
var peaceful := false
var _watching: Actor
var _alarm := 0.0
var _lost := 0.0
var _stride := 0.0
var _heavy := false
var _side := "left"
var _coil_time := 0.0
var _mix := 0.0
var _release := false
var _previous: Sprite2D
var _handoff := 0.0
var _spine := preload("res://src/actors/snake_spine.gd").new()
var _cover: Sprite2D
var _concealed := false
var _crawl := 0.0
var _rustle_wait := 0.0
var _den: Vector2
var _leaf_offset := Vector2.ZERO
var _trail: Array[Vector2] = []


# Only the painted body slips under the leaves. Feet stay on the walkable
# side of the orchard wall, even when a snake is hit mid-emergence.
func take_hedge_cover(hedge: Sprite2D) -> void:
	_cover = hedge
	var toward := hedge.global_position - home
	var hit := KinematicCollision2D.new()
	var travel := toward * 0.55
	if test_move(global_transform, travel, hit):
		travel = hit.get_travel().move_toward(Vector2.ZERO, 3.0)
	_den = home + travel
	_leaf_offset = hedge.global_position + Vector2.UP * 60.0 - _den
	_hide_at_den()


func take_cover(bush: Sprite2D) -> void:
	_cover = bush
	# Sweep the actual feet along both sides before choosing a hiding spot.
	# Keep the bush sorted in front of the route, including the last tail frame.
	_den = home
	for reach in [146.0, 112.0, 76.0, 48.0]:
		for side in [1.0, -1.0]:
			var offset := Vector2(side * reach, -8)
			if not test_move(global_transform, offset):
				_den = home + offset
				break
		if _den != home:
			break
	_cover.global_position = _den + Vector2.DOWN * 21
	_hide_at_den()


func _hide_at_den() -> void:
	global_position = _den
	reset_physics_interpolation()
	_set_concealed(true)
	hide()


func _set_concealed(value: bool) -> void:
	_concealed = value
	if not self is SnakeAmbush:
		hidden_ambush = value
		collision_layer = 0 if value else Combat.LAYER_ENEMY
		hurtbox.set_deferred("monitorable", not value)


func rustle_cover() -> void:
	if not is_instance_valid(_cover):
		return
	Audio.sfx_at("rustle", _cover.global_position, -8.0)
	if _leaf_offset != Vector2.ZERO:
		BerryBush.rustle(_cover)
		return
	var shake := _cover.create_tween().set_trans(Tween.TRANS_SINE)
	shake.tween_property(_cover, "rotation", -0.09, 0.08)
	shake.tween_property(_cover, "rotation", 0.065, 0.12)
	shake.tween_property(_cover, "rotation", 0.0, 0.16)


func show_from_cover() -> void:
	if not _concealed or _rustle_wait > 0.0:
		return
	if not visible and _leaf_offset != Vector2.ZERO:
		rustle_cover()
		_rustle_wait = 0.18
		return
	_set_concealed(false)
	show()
	if _leaf_offset == Vector2.ZERO:
		rustle_cover()


func _crawl_step(goal: Vector2, direction: Vector2) -> void:
	var motion := goal - global_position
	set_facing(direction)
	play_anim("run", false, 1.1)
	_stride += motion.length() * 0.055
	var collision := move_and_collide(motion)
	if collision:
		move_and_collide(collision.get_remainder().slide(collision.get_normal()))


func _update_cover(delta: float) -> void:
	if not is_instance_valid(_cover) or not is_instance_valid(Game.player):
		return
	# Remember bends on a chase so a retreat never cuts through a hedge.
	if not peaceful:
		if _trail.is_empty() or global_position.distance_to(_trail.back()) > 42.0:
			while _trail.size() >= 2 and not test_move(global_transform, _trail[-2] - global_position):
				_trail.pop_back()
			_trail.append(global_position)
		return
	if not _trail.is_empty():
		var back: Vector2 = _trail.back()
		if global_position.distance_to(back) < 3.0:
			_trail.pop_back()
		else:
			_crawl_step(global_position.move_toward(back, delta * 260.0), back - global_position)
		return
	if not Director.busy:
		var leader: Vector2 = Game.player.global_position
		var near := home.distance_to(leader) < (350.0 if _concealed else 455.0)
		if near and Combat.clear_world_path(self, home, leader):
			show_from_cover()
		else:
			_rustle_wait = 0.0
			if not _concealed:
				_set_concealed(true)
	if _rustle_wait > 0.0:
		_rustle_wait = maxf(0.0, _rustle_wait - delta)
		if _rustle_wait == 0.0:
			BerryBush.scatter_leaves(_cover, home)
			_set_concealed(false)
			show()
	if not visible:
		return
	var end := 0.0 if _concealed else 1.0
	if _crawl == end:
		if sprite.animation.begins_with("run_"):
			play_anim("idle")
		return
	var old := _crawl
	_crawl = move_toward(_crawl, end, delta / (0.78 if _concealed else 0.66))
	var along := _den.direction_to(home)
	var bend := sin(TAU * _crawl) * minf(4.0, _den.distance_to(home) * 0.04)
	var point := _den.lerp(home, _crawl) + along.orthogonal() * bend
	_crawl_step(point, along * signf(_crawl - old))
	if _concealed and old > 0.42 and _crawl <= 0.42:
		rustle_cover()
		if _leaf_offset != Vector2.ZERO:
			BerryBush.scatter_leaves(_cover, home)
	if _crawl == end:
		velocity = Vector2.ZERO
		if _concealed:
			hide()
		else:
			play_anim("idle")


func _ready() -> void:
	super._ready()
	# Recut the existing painted cels. Each attack retains its own contact frame.
	var frames := sprite.sprite_frames.duplicate() as SpriteFrames
	for side: String in ["left", "right"]:
		var hit := "hurt_" + side
		var brace := "coil_" + side
		var recoil := "knockback_" + side
		frames.add_animation(brace)
		frames.set_animation_loop(brace, false)
		frames.set_animation_speed(brace, 3.0)
		frames.add_frame(brace, frames.get_frame_texture("idle_" + side, 0), 0.45)
		frames.add_frame(brace, frames.get_frame_texture("attack_" + side, 0), 0.85)
		frames.add_frame(brace, frames.get_frame_texture("attack_" + side, 1), 1.7)
		frames.add_animation(recoil)
		frames.set_animation_loop(recoil, false)
		frames.set_animation_speed(recoil, 15.0)
		for i in [0, 1, 2, 2, 1, 0]:
			frames.add_frame(recoil, frames.get_frame_texture(hit, i))
		frames.set_animation_speed(hit, frames.get_frame_count(hit) / flinch_time)
	sprite.sprite_frames = frames
	add_child(_spine)
	_spine.setup(sprite)


func settle() -> void:
	wild = true
	peaceful = true
	_noticed = false
	velocity = Vector2.ZERO
	_alarm = 0.0
	_lost = 0.0
	target = null
	state = S.IDLE
	_set_tint(0.0)


func _notice() -> void:
	if peaceful and _trail.is_empty():
		_trail.append(global_position)
	peaceful = false
	super._notice()


# Listen for the leader, never a passing companion. Walking is safe even
# in the one-cell hedge lanes. The nest waves explicitly start hostile.
func _undisturbed(delta: float) -> bool:
	if not wild:
		return false
	if _concealed or (peaceful and not _trail.is_empty()):
		_alarm = 0.0
		return true
	var leader := Game.player as Player
	if not is_instance_valid(leader) or Director.busy:
		_alarm = 0.0
		return true
	var offset := leader.global_position - global_position
	var distance := offset.length()
	if not peaceful:
		if state in [S.IDLE, S.WANDER, S.CHASE]:
			var lost := distance > 820.0 or global_position.distance_to(home) > 1050.0 or not Combat.clear_world_path(self,global_position,leader.global_position)
			_lost = _lost + delta if lost else 0.0
			if _lost > 0.65:
				settle()
		if not peaceful:
			return false
	if _crawl == 1.0 and distance < 405.0 and not hidden_ambush:
		set_facing(offset)
		play_anim("idle")
	var noisy := not leader.walking and leader.velocity.length() > leader.move_speed * 0.65
	if distance < 300.0 and noisy and Combat.clear_world_path(self, global_position, leader.global_position):
		if _alarm <= 0.0:
			Audio.sfx_at("snake_hiss",global_position,-5)
			FX.emote(self, "?", body_height + 12, Color("ffe795"))
		_alarm += delta
	else:
		_alarm = maxf(0.0, _alarm - delta * 2.0)
	if _alarm < 0.36:
		return true
	target = leader
	state = S.CHASE
	_notice()
	return false


func _apply_movement(delta: float, speed: float) -> void:
	# A travelling S-curve in the actual path. Ease out as the head plants.
	var forward := move_input
	if state == S.CHASE and forward.length_squared() > 0.2 and stun <= 0:
		_stride += delta * clampf(speed * 0.047, 7.0, 17.0)
		move_input = forward.rotated(0.28 * sin(_stride))
	super._apply_movement(delta,speed)
	move_input = forward


# Watching a passer-by is visual only. Never set the hostile target here.
func _watch_party() -> Vector2:
	var nearest := 480.0
	var chosen: Actor
	for candidate in [Game.player, Game.level.buddy]:
		if not is_instance_valid(candidate) or candidate.dead or not candidate.is_visible_in_tree():
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if candidate == _watching:
			distance -= 48.0
		if distance < nearest and Combat.clear_world_path(self,global_position,candidate.global_position):
			nearest = distance
			chosen = candidate
	_watching = chosen
	if not chosen:
		return Vector2.ZERO
	var offset := chosen.global_position - global_position
	return offset / maxf(offset.length(), 65.0)


func _physics_process(delta: float) -> void:
	if wild and not dead:
		_update_cover(delta)
	super._physics_process(delta)
	if not sprite:
		return
	if _handoff > 0.0:
		_finish_handoff(delta)
	if dead:
		_blend_pose(delta, false)
		return
	var moving := sprite.animation.begins_with("run_")
	var resting := sprite.animation.begins_with("idle_") and (_spine.visible or (state == S.IDLE and not hidden_ambush))
	var coiling := state == S.WINDUP
	if coiling:
		if _coil_time == 0.0:
			velocity = Vector2.ZERO
			_coil_time = maxf(_t, 0.01)
			_spine.begin_coil(facing, strike_reach)
			Audio.sfx_at("snake_hiss",global_position,-8.0)
		_spine.coil(1.0 - clampf(_t / _coil_time, 0.0, 1.0))
	elif state == S.ATTACK and _coil_time > 0.0:
		_release = true
		_coil_time = 0.0
	else:
		_coil_time = 0.0
		if state != S.ATTACK:
			_release = false
		if visible and sprite.visible and (moving or resting) and _flinch <= 0.0:
			var length_left := smoothstep(0.0, 0.72, _crawl) if _concealed else 1.0
			var calm := resting and state == S.IDLE and (not wild or (peaceful and not _concealed and _crawl == 1.0))
			var gaze := _watch_party() if calm else Vector2.ZERO
			if _leaf_offset != Vector2.ZERO:
				var inside := peaceful and _trail.is_empty() and _crawl < 1.0
				_spine.position = _leaf_offset * (1.0 - _crawl) if inside else Vector2.ZERO
				_spine.z_index = -1 if inside else 0
				if inside and not _concealed:
					length_left = smoothstep(0.0, 0.95, _crawl)
			_spine.follow(delta, facing, length_left, calm, gaze)
	if not visible or not sprite.visible:
		_restore_cel()
	else:
		_blend_pose(delta, coiling or ((moving or resting) and _flinch <= 0.0 and state != S.ATTACK))
	var lean := 0.0
	var shift := Vector2.ZERO
	if wild and peaceful and (not _trail.is_empty() or (_crawl > 0 and _crawl < 1)):
		lean = 0.06 * sin(_stride)
	if _flinch > 0.0:
		var t := 1.0 - _flinch / (0.4 if _heavy else flinch_time)
		shift.y = -(19.0 if _heavy else 5.0) * sin(PI*t)
		lean = (0.22 if _heavy else 0.09) * sin(PI*t) * (1 if _side == "left" else -1)
	elif state == S.WINDUP:
		var pull := smoothstep(0.0,1.0,1.0-_t/windup_time)
		shift = (Vector2.UP*9.0 - facing*16.0) * pull
		lean = (0.11 if _side == "left" else -0.11) * pull
	elif state == S.CHASE:
		lean = 0.045 * sin(_stride)
	sprite.rotation = lerp_angle(sprite.rotation,lean,1.0-exp(-22*delta))
	sprite.position = sprite.position.lerp(shift,1.0-exp(-24*delta))



func _tick(delta: float) -> void:
	if _undisturbed(delta):
		return
	_flinch = maxf(0.0, _flinch - delta)
	super._tick(delta)
	if state == S.WINDUP and _flinch <= 0.0 and not sprite.animation.begins_with("coil_"):
		play_anim("coil",true,1.0 / maxf(_t,0.1))


## Snakes are drawn facing left and right (the green one also up and down).
## Without a match for the facing, use the side the snake leans towards.
func play_anim(base: String, restart := false, speed := 1.0) -> String:
	if _flinch > 0.0 and base in ["idle", "run"] and state != S.ATTACK:
		base = "knockback" if _heavy else "hurt"
	if sprite == null or sprite.sprite_frames == null:
		return ""
	if absf(facing.x) > 0.16:
		_side = "left" if facing.x < 0 else "right"
	var n := base + "_" + dir_name
	if not has_anim(n):
		n = base + "_" + _side
		if not has_anim(n):
			return super.play_anim(base, restart, speed)
	sprite.flip_h = false
	sprite.speed_scale = speed
	if sprite.animation != n or restart or not sprite.is_playing():
		var turn := base == "run" and sprite.animation.begins_with("run_") and not restart
		var stride_frame := sprite.frame
		var phase := sprite.frame_progress
		var primed := base == "attack" and sprite.animation.begins_with("coil_")
		if base in ["death","hurt","knockback"] and not _spine.visible and sprite.animation != n:
			_capture_pose()
		sprite.play(n)
		if turn:
			sprite.set_frame_and_progress(stride_frame % sprite.sprite_frames.get_frame_count(n),phase)
		elif restart:
			sprite.frame = 1 if primed else 0
	return n


# Follow the actor during impact rather than leaving a world-space ghost.
func _capture_pose() -> void:
	if not is_instance_valid(_previous):
		_previous = Sprite2D.new()
		_previous.centered = false
		add_child(_previous)
	_previous.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	_previous.offset = sprite.offset
	_previous.transform = sprite.transform
	_previous.material = mat
	_previous.show()
	_previous.modulate.a = 1.0
	sprite.self_modulate.a = 0.0
	_handoff = 0.09


func _finish_handoff(delta: float) -> void:
	_handoff = maxf(0.0, _handoff - delta)
	var old := smoothstep(0.0,0.09,_handoff)
	_previous.modulate.a = old
	_previous.scale.y = lerpf(0.82,1.0,old)
	_previous.visible = _handoff > 0.0
	sprite.self_modulate.a = 1.0 - old


func _on_hurt(hit: Combat.Hit) -> void:
	super._on_hurt(hit)
	peaceful = false
	_heavy = hit.heavy
	var force := 740.0 if hit.heavy else 480.0
	knock = hit.direction * maxf(hit.knockback,force) * (1.0-knockback_resist)
	_spine.stop_flick()
	if hp <= 0:
		return
	if state != S.ATTACK or not _hit_done:
		_flinch = 0.4 if hit.heavy else flinch_time
		state = S.RECOVER
		_t = _flinch
		velocity = Vector2.ZERO
		_set_tint(0.0)
		play_anim("knockback" if hit.heavy else "hurt", true)


# Keep the authored strike, recoil and collapse cels playing on their normal
# clocks. Blend the moving spine into them before the contact frame.
func _blend_pose(delta: float, use_spine: bool) -> void:
	if not _spine.visible:
		return
	var duration := 0.085 if _release else 0.115
	if use_spine and not _concealed and wild and peaceful and _crawl < 1.0:
		_mix = 1.0
	_mix = move_toward(_mix, 1.0 if use_spine else 0.0, delta / duration)
	var weight := smoothstep(0.0,1.0,_mix)
	if _release:
		_spine.coil(1.0, 1.0 - weight)
	elif not use_spine:
		_spine.scale.y = 1.0 - (1.0 - weight) * (0.48 if dead else 0.24)
		_spine.position = sprite.position * (1.0 - weight)
		_spine.modulate = _spine.modulate.lerp(Color.WHITE, minf(1.0, delta*9.0))
	_spine.modulate.a = weight
	sprite.self_modulate.a = 1.0 - weight
	if shadow:
		shadow.visible = weight < 0.5 and not hidden_ambush
	if _mix <= 0.0:
		_restore_cel()


func _restore_cel() -> void:
	_mix = 0.0
	_release = false
	_spine.reset()
	sprite.self_modulate.a = 1.0
	if shadow and not (self is SnakeAmbush and hidden_ambush):
		shadow.show()


func _on_death() -> void:
	_spine.stop_flick()
	_release = false
	_coil_time = 0.0
	state = S.RECOVER
	_hit_done = true
	_set_tint(0.0)
	sprite.rotation = 0
	sprite.position = Vector2.ZERO
	if shadow:
		create_tween().tween_property(shadow,"modulate:a",0.0,0.85)
	await super._on_death()


func _start_strike() -> void:
	# Commit to the direction of the coil. A sidestep can beat the bite.
	var aim := facing
	if is_instance_valid(target) and not self is SnakeTank:
		var to := target.global_position - global_position
		aim = aim.rotated(clampf(aim.angle_to(to), -0.32, 0.32))
	_set_tint(0.0)
	state = S.ATTACK
	_hit_done = false
	set_facing(aim)
	var room := attack_range
	if is_instance_valid(target):
		room = maxf(0, (target.global_position - global_position).dot(aim) - strike_reach * 0.65)
	velocity = aim * minf(lunge_speed, sqrt(room * 3000.0))
	play_anim("attack", true, 1.25)
	if lunge_speed > 0.0:
		Audio.sfx_at("bite", global_position, -4.0)


func _on_anim_done() -> void:
	if state == S.ATTACK and combo_chance > 0.0 and not _combo_used and randf() < combo_chance \
			and is_instance_valid(target) and global_position.distance_to(target.global_position) < attack_range * 1.4:
		# A second, faster bite: same red tell, half as long.
		_combo_used = true
		state = S.WINDUP
		_t = windup_time * 0.5
		_set_tint(1.0)
		play_anim("idle")
		return
	_combo_used = false
	super._on_anim_done()
