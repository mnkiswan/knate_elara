class_name BossDraegon
extends Actor
## Draegon, the Forest King. Pattern-based boss with two phases:
##  • Wing Slam  – leaps to your position, shockwave on landing
##  • Feather Volley – fan of cursed feathers
##  • Thorn Charge – telegraphed straight dash across the arena
##  • Phase 2 (≤50%): roars, summons Thornguards, faster & double slams.

signal phase_changed(phase: int)
signal defeated

const FEATHER := preload("res://assets/fx/feather.png")

var phase := 1
var active := false
var target: Node2D = null
var _busy := false
var _cd := 1.5
var _last := ""
var _summoned := false
var _arena_center := Vector2.ZERO


func _ready() -> void:
	team = Team.ENEMY
	display_name = "Draegon, the Forest King"
	super._ready()
	knockback_resist = 0.92
	_arena_center = global_position


func start_fight(center: Vector2) -> void:
	_arena_center = center
	active = true
	_cd = 1.2
	UI.show_boss_bar(self)


func _tick(delta: float) -> void:
	target = Game.player as Node2D
	if not active or target == null or Director.busy:
		move_input = Vector2.ZERO
		_apply_movement(delta, move_speed)
		play_anim("idle")
		return
	if _busy:
		return
	_cd -= delta
	var to := target.global_position - global_position
	set_facing(to)
	if _cd <= 0.0:
		_choose_attack(to.length())
		return
	# Prowl: keep mid distance, drift around the player.
	var want := 380.0
	var dir := to.normalized()
	if to.length() > want + 80.0:
		move_input = dir
	elif to.length() < want - 120.0:
		move_input = -dir * 0.7
	else:
		move_input = dir.orthogonal() * 0.6
	play_anim("run" if move_input != Vector2.ZERO else "idle")
	_apply_movement(delta, move_speed)


func _choose_attack(dist: float) -> void:
	var options := ["slam", "volley", "charge"]
	options.erase(_last)
	if dist < 260.0:
		options = ["slam", "slam", "charge"]
	var pick: String = options[randi() % options.size()]
	_last = pick
	match pick:
		"slam":
			_wing_slam()
		"volley":
			_feather_volley()
		"charge":
			_thorn_charge()


func _end_attack(cooldown: float) -> void:
	_busy = false
	_cd = cooldown * (0.65 if phase == 2 else 1.0)


# ----------------------------------------------------------------- slam
func _wing_slam() -> void:
	_busy = true
	var reps := 2 if phase == 2 else 1
	for i in reps:
		if dead:
			return
		var land := target.global_position
		var tele := FX.telegraph(land, 250.0, 0.9)
		play_anim("slam", true)
		Audio.sfx_at("boss_roar_short", global_position, -4.0)
		await get_tree().create_timer(0.3, false).timeout
		if dead:
			return
		# Leap arc
		var from := global_position
		var t := create_tween()
		t.tween_method(func(v: float) -> void:
			global_position = from.lerp(land, v)
			sprite.position.y = -sin(v * PI) * 260.0, 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE)
		await t.finished
		sprite.position.y = 0.0
		if is_instance_valid(tele):
			tele.queue_free()
		Game.shake(0.65)
		Game.hitstop(0.06)
		Audio.sfx_at("slam", global_position)
		FX.ring(global_position, 300.0, Color(0.6, 1.0, 0.5, 0.9), 0.5)
		FX.dust(global_position, Color(0.5, 0.45, 0.4, 0.8), 22)
		Combat.strike(self, global_position, 250.0, 2, 650.0, true)
		await get_tree().create_timer(0.35, false).timeout
	_end_attack(1.6)


# --------------------------------------------------------------- volley
func _feather_volley() -> void:
	_busy = true
	move_input = Vector2.ZERO
	play_anim("idle")
	if mat:
		mat.set_shader_parameter("tint_color", Color(0.7, 0.4, 1.6))
		create_tween().tween_method(func(v: float) -> void: mat.set_shader_parameter("tint", v), 0.0, 0.9, 0.5)
	Audio.sfx_at("wing_flap", global_position)
	await get_tree().create_timer(0.55, false).timeout
	if dead:
		return
	if mat:
		mat.set_shader_parameter("tint", 0.0)
	var waves := 2 if phase == 2 else 1
	for w in waves:
		var count := 9 if phase == 2 else 7
		var base := (target.global_position - global_position).angle()
		var spread := deg_to_rad(70.0)
		for i in count:
			var a := base - spread * 0.5 + spread * (float(i) / float(count - 1)) + (deg_to_rad(5.0) if w == 1 else 0.0)
			var p := Projectile.new()
			p.team = 1
			p.speed = 760.0
			p.damage = 1
			p.source = self
			Game.level.add_fx(p)
			p.setup(global_position + Vector2(0, -150), Vector2.from_angle(a), FEATHER, Color(1.0, 0.75, 1.0), 0.9)
		Audio.sfx_at("feathers", global_position)
		await get_tree().create_timer(0.45, false).timeout
	_end_attack(1.4)


# --------------------------------------------------------------- charge
func _thorn_charge() -> void:
	_busy = true
	var dir := (target.global_position - global_position).normalized()
	set_facing(dir)
	play_anim("idle")
	# Telegraph lane
	var lane := Line2D.new()
	lane.width = 150.0
	lane.default_color = Color(1.0, 0.2, 0.2, 0.0)
	lane.points = PackedVector2Array([Vector2.ZERO, dir * 1100.0])
	lane.z_index = -5
	Game.level.add_fx(lane)
	lane.global_position = global_position
	var lt := lane.create_tween()
	lt.tween_property(lane, "default_color:a", 0.35, 0.5)
	Audio.sfx_at("boss_roar_short", global_position, -2.0)
	await get_tree().create_timer(0.7, false).timeout
	lane.queue_free()
	if dead:
		return
	var hit_list: Array = []
	var dur := 0.75
	var tt := 0.0
	play_anim("run", true, 2.0)
	Audio.sfx_at("dash", global_position)
	while tt < dur and not dead:
		var d := get_physics_process_delta_time()
		tt += d
		velocity = dir * 1350.0
		move_and_slide()
		if get_slide_collision_count() > 0:
			Game.shake(0.5)
			FX.dust(global_position, Color(0.6, 0.5, 0.4, 0.8), 16)
			Audio.sfx_at("slam", global_position, -4.0)
			break
		if int(tt * 60.0) % 2 == 0:
			FX.ghost(sprite, Color(1.0, 0.4, 0.4, 0.5))
		hit_list += Combat.strike(self, global_position + Vector2(0, -120), 130.0, 2, 700.0, true, hit_list)
		await get_tree().physics_frame
	velocity = Vector2.ZERO
	play_anim("idle")
	await get_tree().create_timer(0.5, false).timeout
	_end_attack(1.5)


# ---------------------------------------------------------------- damage
func take_hit(hit: Combat.Hit) -> bool:
	if not active:
		return false
	var ok := super.take_hit(hit)
	if ok and phase == 1 and hp <= max_hp / 2:
		_enter_phase_two()
	return ok


func _enter_phase_two() -> void:
	phase = 2
	phase_changed.emit(2)
	_busy = true
	Game.shake(0.8)
	FX.ring(global_position, 500.0, Color(1.0, 0.3, 0.3, 0.9), 0.8)
	Audio.sfx_at("boss_roar", global_position)
	flash(Color(1, 0.3, 0.3), 0.6)
	UI.toast("Draegon is enraged!")
	await get_tree().create_timer(0.9, false).timeout
	if not _summoned and not dead:
		_summoned = true
		for off in [Vector2(-420, -120), Vector2(420, -120)]:
			var g: Node2D = load("res://scenes/actors/thornguard.tscn").instantiate()
			Game.level.add_actor(g, _arena_center + off)
			FX.smoke(_arena_center + off, Color(0.3, 0.7, 0.3, 0.9), 24)
	_busy = false
	_cd = 0.8


func _on_death() -> void:
	active = false
	UI.hide_boss_bar()
	Engine.time_scale = 0.25
	Game.shake(1.0)
	Audio.sfx("boss_die")
	FX.ring(global_position, 700.0, Color(1, 0.9, 0.6, 1.0), 1.2)
	await get_tree().create_timer(1.2, true, false, true).timeout
	Engine.time_scale = 1.0
	defeated.emit()
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self and e is Actor and not e.dead:
			e.die()
	if mat:
		mat.set_shader_parameter("edge_color", Color(0.6, 1.0, 0.5))
		var t := create_tween()
		t.tween_method(func(v: float) -> void: mat.set_shader_parameter("dissolve", v), 0.0, 1.0, 2.0)
		await t.finished
	visible = false
