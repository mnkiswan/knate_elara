class_name SnakeAmbush
extends Snake
## Ember Adder (red): lives underground. A dirt mound creeps after you; when
## it catches up the ground under you glows red, and a moment later the snake
## bursts out in a leaping bite. It fights in the open for a few seconds (or
## until you land a few hits), then digs back in. Can't be hit while buried,
## and auto-aim skips it, so the fight is about reading the mound.

@export var burrow_speed := 300.0
@export var tell_time := 0.75
@export var erupt_radius := 105.0
@export var erupt_damage := 2
@export var surface_time := 5.0
@export var hits_to_dig := 3
@export var chase_limit := 3.2   ## seconds of tracking before it erupts anyway

enum P { UNDER, TELL, UP }

var phase := P.UP
var _phase_t := 0.0
var _hits_taken := 0
var _mound: Node2D
var _trail_t := 0.0
var _awake := false


func _ready() -> void:
	super._ready()
	_mound = Node2D.new()
	_mound.z_index = -1
	_mound.draw.connect(_draw_mound)
	add_child(_mound)
	_go_under(true)


# Leave the scales visible while travelling. Only the waiting adder burrows.
func _update_cover(delta: float) -> void:
	super._update_cover(delta)
	if phase != P.UNDER:
		return
	# Rest with the head above the dirt. Stay burrowed for combat until
	# the warning ring resolves, just like the adder in a nest wave.
	var watching := peaceful and visible
	if sprite.visible and not watching and visible:
		FX.dust(global_position, Color(0.53,0.37,0.24,0.85), 10)
	sprite.visible = watching
	_mound.visible = not watching or (_crawl == 1.0 and _trail.is_empty())


func _draw_mound() -> void:
	var dirt := Color(0.36, 0.25, 0.16, 0.95)
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(Vector2(cos(a) * 58.0, sin(a) * 18.0 - absf(sin(a * 0.5)) * 6.0))
	_mound.draw_colored_polygon(pts, dirt)
	_mound.draw_circle(Vector2(-22, -8), 9.0, Color(0.48, 0.35, 0.22))
	_mound.draw_circle(Vector2(14, -10), 11.0, Color(0.44, 0.31, 0.2))
	_mound.draw_circle(Vector2(30, -2), 6.0, Color(0.52, 0.38, 0.25))


func _go_under(first := false) -> void:
	phase = P.UNDER
	_phase_t = 0.0
	_hits_taken = 0
	state = S.IDLE
	_set_tint(0.0)
	hidden_ambush = true
	collision_layer = 0
	if hurtbox:
		hurtbox.set_deferred("monitorable", false)
	if not first:
		FX.dust(global_position, Color(0.42, 0.3, 0.18, 0.85), 16)
		Audio.sfx_at("rustle", global_position, -2.0)
	if sprite:
		sprite.visible = false
	if shadow:
		shadow.visible = false
	_mound.visible = true
	_mound.scale = Vector2(0.2, 0.2)
	_mound.create_tween().tween_property(_mound, "scale", Vector2.ONE, 0.3)


func _surface() -> void:
	phase = P.UP
	_phase_t = surface_time
	hidden_ambush = false
	collision_layer = Combat.LAYER_ENEMY
	if hurtbox:
		hurtbox.monitorable = true
	_mound.visible = false
	_mound.position = Vector2.ZERO
	if sprite:
		sprite.visible = true
	if shadow:
		shadow.visible = true
	_notice()
	if is_instance_valid(target):
		set_facing(target.global_position - global_position)
	# The eruption itself is the hit: everything inside the glowing ring.
	var hits := Combat.strike(self, global_position + Vector2(0, -20), erupt_radius, erupt_damage, 560.0, true)
	if not hits.is_empty():
		Audio.sfx_at("bite", global_position)
	FX.dust(global_position, Color(0.45, 0.32, 0.2, 0.9), 26)
	FX.ring(global_position, erupt_radius * 1.3, Color(1.0, 0.45, 0.3, 0.8))
	Audio.sfx_at("ambush", global_position)
	Game.shake(0.22)
	# Then the leap from the art: a short hop forward, no second hit.
	state = S.ATTACK
	_hit_done = true
	velocity = facing * lunge_speed * 0.5
	if play_anim("attack", true) == "":
		state = S.RECOVER
		_t = recover_time


func _tick(delta: float) -> void:
	match phase:
		P.UNDER:
			if not _undisturbed(delta):
				_tick_under(delta)
		P.TELL:
			_flinch = 0.0
			_phase_t -= delta
			move_input = Vector2.ZERO
			_apply_movement(delta, burrow_speed)
			_mound.position = Vector2(randf_range(-4, 4), randf_range(-2, 2))
			# The head rises through the warning mound before the eruption.
			if _phase_t <= windup_time:
				if state != S.WINDUP:
					state = S.WINDUP
					if is_instance_valid(target):
						set_facing(target.global_position - global_position)
					sprite.show()
					play_anim("coil", true, 1.0 / windup_time)
				_t = _phase_t
			if _phase_t <= 0.0:
				_mound.position = Vector2.ZERO
				_surface()
		P.UP:
			super._tick(delta)
			_phase_t -= delta
			if dead or Director.busy:
				return
			var calm := state in [S.CHASE, S.RECOVER, S.IDLE, S.WANDER]
			if calm and (_phase_t <= 0.0 or _hits_taken >= hits_to_dig):
				_go_under()


func _tick_under(delta: float) -> void:
	if Director.busy:
		move_input = Vector2.ZERO
		_apply_movement(delta, burrow_speed)
		return
	if not is_instance_valid(target) or target.get("dead"):
		target = Combat.nearest_enemy_of(self, aggro_range * (1.6 if _awake else 1.0))
	if target == null:
		move_input = Vector2.ZERO
		_apply_movement(delta, burrow_speed)
		return
	if not _awake:
		_awake = true
		_notice()
	_phase_t += delta
	var to := target.global_position - global_position
	move_input = to.normalized() if to.length() > 20.0 else Vector2.ZERO
	_apply_movement(delta, burrow_speed)
	_trail_t -= delta
	if _trail_t <= 0.0:
		_trail_t = 0.12
		FX.dust(global_position + Vector2(randf_range(-30, 30), 0), Color(0.42, 0.3, 0.18, 0.7), 3)
	_mound.rotation = sin(_phase_t * 14.0) * 0.06
	if to.length() < 60.0 or _phase_t > chase_limit:
		phase = P.TELL
		_phase_t = tell_time
		_mound.rotation = 0.0
		move_input = Vector2.ZERO
		FX.telegraph(global_position, erupt_radius, tell_time + 0.1, Color(1.0, 0.3, 0.15, 0.7))
		Audio.sfx_at("rustle", global_position)


func _on_hurt(hit: Combat.Hit) -> void:
	_hits_taken += 1
	super._on_hurt(hit)
