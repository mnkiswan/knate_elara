extends Companion

const ARROW := preload("res://assets/fx/arrow.png")
const Motion = preload("res://src/actors/snow_motion.gd")

enum ShotState { FOLLOW, AIM, RECOVER }

@export var sheet: Texture2D
var shot_state := ShotState.FOLLOW
var _shot_time := 0.0


func _ready() -> void:
	if sheet:
		add_child(Motion.make_sprite(sheet, body_height))
	super._ready()
	if sheet:
		Motion.new().install(self, 3)


func _tick(delta: float) -> void:
	if Director.busy:
		move_input = Vector2.ZERO
		_apply_movement(delta, move_speed)
		return
	if shot_state == ShotState.FOLLOW:
		super._tick(delta)
		return
	_life -= delta
	if _life <= 0.0:
		vanish()
		return
	move_input = Vector2.ZERO
	_apply_movement(delta, move_speed)
	_shot_time -= delta
	if shot_state == ShotState.AIM:
		if is_instance_valid(_target) and not _target.get("dead"):
			set_facing(_target.global_position - global_position)
			play_anim("windup" if sheet else "idle")
			if _shot_time <= 0.0:
				_fire(_target.global_position - global_position)
		else:
			shot_state = ShotState.FOLLOW
	elif _shot_time <= 0.0:
		shot_state = ShotState.FOLLOW


func _attack() -> void:
	shot_state = ShotState.AIM
	_shot_time = 0.33
	play_anim("windup" if sheet else "idle", true)


func _fire(aim: Vector2) -> void:
	shot_state = ShotState.RECOVER
	_shot_time = 0.45
	_atk_cd = attack_cooldown
	play_anim("attack" if sheet else "run", true)
	var arrow := Projectile.new()
	arrow.team = 0
	arrow.speed = 940.0
	arrow.damage = attack_damage
	arrow.source = self
	Game.level.add_fx(arrow)
	arrow.setup(global_position + Vector2(0,-62) + aim.normalized() * 32.0,
		aim.normalized(), ARROW, Color("#f0d9aa"), 0.56)
	Audio.sfx_at("swing", global_position, -8.0)
