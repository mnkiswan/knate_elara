extends Enemy

const Motion = preload("res://src/actors/snow_motion.gd")
const SnowFX = preload("res://src/fx/snow_effects.gd")

@export var sheet: Texture2D
@export var frost_spell := false
@export var royal_soldier := false
var _spell_timer := 2.5
var _casting := false
var _cast_count := 0


func _ready() -> void:
	add_child(Motion.make_sprite(sheet, body_height))
	super._ready()
	Motion.new().install(self, 4 if frost_spell else 0)


func _start_strike() -> void:
	super._start_strike()
	_cd = attack_cooldown


func _tick(delta: float) -> void:
	if not Director.busy and state == S.RECOVER and stun > 0.0 and not _casting:
		_cd = maxf(0.0, _cd - delta)
		_t -= delta
		move_input = Vector2.ZERO
		_apply_movement(delta, move_speed)
		play_anim("hurt")
		return
	if not frost_spell or Director.busy or dead:
		super._tick(delta)
		_show_combat_pose()
		return
	if _casting:
		move_input = Vector2.ZERO
		_apply_movement(delta, move_speed)
		return
	_spell_timer -= delta
	var victim := Combat.nearest_enemy_of(self, 1080.0)
	if victim and _spell_timer <= 0.0 and state in [S.IDLE, S.CHASE, S.RECOVER]:
		_cast(victim)
		return
	super._tick(delta)
	_show_combat_pose()


func _show_combat_pose() -> void:
	if dead or Director.busy:
		return
	if state == S.WINDUP:
		if royal_soldier and not sprite.animation.begins_with("windup"):
			var warning := SnowFX.sigil(Game.level.fx_layer, global_position + facing * strike_reach, strike_radius,
				Color("#f07558cd"), maxf(0.1, _t))
			warning.z_index = -2
		play_anim("windup")
	elif state == S.RECOVER and stun > 0.0:
		play_anim("hurt")


func _on_hurt(hit: Combat.Hit) -> void:
	super._on_hurt(hit)
	if not frost_spell and state == S.ATTACK:
		state = S.RECOVER
		_t = maxf(stun, 0.28)
		play_anim("hurt", true)


func _cast(victim: Node2D) -> void:
	_casting = true
	_spell_timer = 2.6 if hp <= max_hp / 2 else 3.5
	var aim := (victim.global_position - global_position).normalized()
	set_facing(aim)
	play_anim("cast", true)
	flash(Color("#b7e8ff"), 0.6)
	FX.ring(global_position, 135.0, Color("#a4d9ff"), 0.58)
	_cast_count += 1
	if _cast_count % 2 == 0:
		await _frost_sentence(victim.global_position)
		_casting = false
		return
	await get_tree().create_timer(0.58, false).timeout
	_casting = false
	if dead or Director.busy:
		return
	var spread := 2 if hp <= max_hp / 2 else 1
	for index in range(-spread, spread + 1):
		var bolt := Projectile.new()
		bolt.speed = 630.0
		bolt.damage = 2
		bolt.source = self
		Game.level.add_fx(bolt)
		bolt.setup(global_position + Vector2(0,-62) + aim * 35.0,
			aim.rotated(index * 0.21), FX.soft_tex(), Color("#9de9ff"), 0.5)
	Audio.sfx_at("summon", global_position, -7.0)


func _frost_sentence(center: Vector2) -> void:
	var radius := 130.0
	var sites := [center]
	if hp <= max_hp / 2:
		sites.append(center + (center - global_position).normalized() * 240.0)
	for site in sites:
		var warning := SnowFX.sigil(Game.level.fx_layer, site, radius, Color("#8ee3ffd9"), 0.9)
		warning.z_index = -2
	await get_tree().create_timer(0.9, false).timeout
	if dead:
		return
	for site in sites:
		Combat.strike(self, site - Vector2(0, 60), radius, 2, 460.0)
		FX.ring(site, radius, Color("#d8f3ff"), 0.35)
		FX.dust(site, Color("#b0e1fb"), 16)
	Audio.sfx_at("summon", global_position, -7.0)
