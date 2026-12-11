class_name EnemySpitter
extends Enemy
## Poison Spitter snake: keeps its distance and spits venom instead of lunging.
## Uses the normal Enemy telegraph (red tint during windup), so it stays fair.

const SPIT := preload("res://assets/fx/spit.png")

@export var spit_speed := 620.0
@export var keep_away := 260.0   ## backs off if the player gets closer than this


func _do_chase(delta: float) -> void:
	if target and is_instance_valid(target) and not target.get("dead"):
		var to := target.global_position - global_position
		if to.length() < keep_away:
			set_facing(to)
			move_input = (-to.normalized() + _separation() * 0.6).limit_length(1.0)
			play_anim("run")
			_apply_movement(delta, move_speed)
			if _cd <= 0.0:
				state = S.WINDUP
				_t = windup_time
				_set_tint(1.0)
			return
	super._do_chase(delta)


func _do_strike() -> void:
	_hit_done = true
	if target == null or not is_instance_valid(target):
		return
	var from := global_position + Vector2(0, -body_height * 0.45)
	var aim := (target.global_position + Vector2(0, -50)) - from
	var p := Projectile.new()
	p.team = 1
	p.speed = spit_speed
	p.damage = attack_damage
	p.source = self
	Game.level.add_fx(p)
	p.setup(from + aim.normalized() * 30.0, aim, SPIT, Color(0.55, 1.0, 0.35), 0.8)
	Audio.sfx_at("snake_hiss", global_position, -2.0)
