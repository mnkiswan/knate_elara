class_name SnowShieldmaiden
extends Companion
## The Dead Shieldmaiden (Captain Runa). A defensive soul:
##  * plants herself between Knate and the nearest threat,
##  * swats enemy projectiles (arrows, frost bolts) out of the air,
##  * while Knate stands close behind her he takes half damage (see Player.take_hit),
##  * shield-bashes anything that walks into her (small damage, big knockback).

const Motion = preload("res://src/actors/snow_motion.gd")

@export var sheet: Texture2D
@export var block_radius := 190.0     ## projectiles inside this circle are destroyed
@export var guard_radius := 230.0     ## Knate inside this circle takes half damage
@export var bash_knockback := 760.0

var _bash_cd := 0.0
var _ring_t := 0.0


func _ready() -> void:
	add_child(Motion.make_sprite(sheet, body_height))
	super._ready()
	Motion.new().install(self, 0)
	modulate = Color(0.72, 0.86, 1.25, 0.95)


## True while Knate is sheltering close to her.
func guards(who: Node2D) -> bool:
	return not dead and is_instance_valid(who) and who.global_position.distance_to(global_position) < guard_radius


func _tick(delta: float) -> void:
	if Director.busy:
		move_input = Vector2.ZERO
		_apply_movement(delta, move_speed)
		return
	if leader == null or not is_instance_valid(leader):
		leader = Game.player as Node2D
	if lifetime > 0.0:
		_life -= delta
		if _life <= 0.0:
			vanish()
			return
	_bash_cd = maxf(0.0, _bash_cd - delta)
	_block_projectiles()
	_pulse_ring(delta)
	if leader == null:
		return
	var threat := Combat.nearest_enemy_of(leader, engage_range)
	var goal: Vector2
	if threat:
		# Stand a step in front of Knate, facing the threat.
		var dir := (threat.global_position - leader.global_position).normalized()
		goal = leader.global_position + dir * 120.0
		set_facing(dir)
		if threat.global_position.distance_to(global_position) < attack_range and _bash_cd <= 0.0:
			_bash(threat)
	else:
		goal = leader.global_position + Vector2(-90, 30)
	var to := goal - global_position
	move_input = to.normalized() if to.length() > 24.0 else Vector2.ZERO
	if move_input != Vector2.ZERO and threat == null:
		set_facing(move_input)
	play_anim("run" if move_input != Vector2.ZERO else "idle")
	_apply_movement(delta, move_speed)


func _block_projectiles() -> void:
	if Game.level == null:
		return
	var shield := global_position + Vector2(0, -body_height * 0.45)
	for p in Game.level.fx_layer.get_children():
		if p is Projectile and p.team == 1 and (p as Node2D).global_position.distance_to(shield) < block_radius:
			FX.hit_spark((p as Node2D).global_position, Color(0.75, 0.9, 1.0))
			Audio.sfx_at("hit_armor", global_position, -6.0)
			p.queue_free()


func _bash(target: Node2D) -> void:
	_bash_cd = attack_cooldown
	play_anim("attack", true)
	Audio.sfx_at("hit_heavy", global_position, -6.0)
	var center := global_position + Vector2(0, -body_height * 0.4) + facing * attack_range * 0.5
	Combat.strike(self, center, 100.0, attack_damage, bash_knockback)


func _pulse_ring(delta: float) -> void:
	_ring_t -= delta
	if _ring_t <= 0.0:
		_ring_t = 1.6
		FX.ring(global_position, guard_radius, Color(0.6, 0.8, 1.0, 0.35), 0.5)
