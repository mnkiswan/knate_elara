class_name EnemySpitter
extends Snake
## Venom Spitter (pink): keeps its distance and spits purple venom instead of
## lunging. Each glob is aimed where you stand and splashes into a poison
## puddle when it lands, so keep moving. Every third spit is a fan of three.
## Uses the normal Enemy telegraph (red tint during windup), so it stays fair.

const BLOB := preload("res://assets/fx/venom_blob.png")

@export var spit_speed := 560.0
@export var keep_away := 260.0   ## backs off if the player gets closer than this
@export var fan_every := 3

var _spits := 0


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
	_spits += 1
	var from := global_position + Vector2(facing.x * 40.0, -body_height * 0.55)
	var goal := target.global_position + Vector2(0, -20)
	var aim := goal - from
	var spread := [0.0]
	if fan_every > 0 and _spits % fan_every == 0:
		spread = [-0.32, 0.0, 0.32]
	for a in spread:
		var p := VenomBlob.new()
		p.team = 1
		p.speed = spit_speed
		p.damage = attack_damage
		p.source = self
		p.art_rotation = PI
		p.impact_color = Color(0.85, 0.4, 1.0)
		# Land where the player stood (a little past it for the fan).
		p.lifetime = clampf(aim.length() / spit_speed + 0.08, 0.25, 1.6)
		Game.level.add_fx(p)
		p.setup(from + aim.normalized().rotated(a) * 30.0, aim.rotated(a), BLOB, Color(1, 1, 1), 1.0)
	Audio.sfx_at("snake_hiss", global_position, -2.0)
