class_name Player
extends Actor
## Player-controlled hero (Knate or Elara). 8-way movement, buffered combo
## attacks with frame-accurate hits, i-frame dash with afterimages,
## context interaction and (for Knate) the Necromancer summon.

const STICK_TEXTURE := preload("res://assets/fx/stick.png")
const STICK_SPEED := 1100.0
const STICK_RANGE := 650.0

signal attacked(combo_index: int)
signal hit_received(amount: int, source_direction: Vector2)

@export var character_id := "knate"
@export var combo_damage: Array[int] = [2, 2, 4]
@export var attack_reach := 70.0
@export var attack_radius := 92.0
@export var dash_speed := 1250.0
@export var dash_time := 0.16
@export var dash_cooldown := 0.42
@export var can_summon := false
@export var throws_sticks := false
@export var portrait_head: Texture2D

enum State { MOVE, ATTACK, DASH, DEAD }

var check_in_pose := ""
var state := State.MOVE
var controls_enabled := true
var armed := true
var close_range_assist := 0.0
var aim_assist := true   ## Elara's sticks lock onto the nearest foe
var basement_melee := false
var basement_breakable_aim := false
var combo := 0
var _combo_buffer := false
var _hit_done := false
# Keep the next sword stroke across a dodge, including the end of recovery.
const DASH_LINK_TIME := 0.26
var _dash_link := 0.0
var _next_stroke := 0
var _after_dash := false
var _lunging := false
var _dash_t := 0.0
var _dash_cd := 0.0
var _dash_dir := Vector2.ZERO
var _ghost_t := 0.0
var _focus: Node = null
var _steps := preload("res://src/world/footsteps.gd").new()
var _summon: Node = null
var _attack_names: Array[String] = []
var _aim_target: Node2D = null


func _ready() -> void:
	team = Team.PLAYER
	hurt_iframes = 0.9
	blink_on_hit = false
	super._ready()
	add_to_group("player")
	for i in 3:
		if has_anim("attack%d_down" % (i + 1)):
			_attack_names.append("attack%d" % (i + 1))
	if sprite:
		sprite.frame_changed.connect(_on_frame_changed)
		sprite.animation_finished.connect(_on_anim_finished)


func _tick(delta: float) -> void:
	_dash_cd = maxf(0.0, _dash_cd - delta)
	if _dash_link > 0.0:
		_dash_link = maxf(0.0, _dash_link - delta)
		if _dash_link == 0.0:
			_clear_dash_link()
	match state:
		State.MOVE:
			_state_move(delta)
		State.ATTACK:
			_state_attack(delta)
		State.DASH:
			_state_dash(delta)
	_update_focus()


# Only movement is allowed between cooking stations. Attacks and
# world interactions remain blocked by Director during the recipe.
var kitchen_walk := false


func _input_vector() -> Vector2:
	if not controls_enabled or (Director.busy and not kitchen_walk):
		return Vector2.ZERO
	var physical := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var touch := UI.touch.movement_vector() if is_instance_valid(UI.touch) else Vector2.ZERO
	return (physical + touch).limit_length()


func _state_move(delta: float) -> void:
	move_input = _input_vector()
	if Input.is_key_pressed(KEY_SHIFT):
		move_input = move_input.limit_length(WALK_PACE)
	if stun > 0.0:
		move_input = Vector2.ZERO
		if sprite and (sprite.animation.begins_with("hurt_") or sprite.animation.begins_with("knockback_")):
			_apply_movement(delta, move_speed)
			return
	if move_input != Vector2.ZERO:
		set_facing(move_input)
		_play_stride(move_input.length() * stride_scale(move_input))
	else:
		walking = false
		play_anim(check_in_pose if check_in_pose != "" and not Director.busy and not Game.transitioning else "idle")
	_apply_movement(delta, move_speed * stride_scale(move_input))
	if not controls_enabled or Director.busy or stun > 0.0:
		return
	if can_summon:
		for i in 3:
			if Input.is_action_just_pressed("slot_%d" % (i + 1)):
				_select_soul(_slots()[i])
		if Input.is_action_just_pressed("grimoire_next") or Input.is_action_just_pressed("grimoire_prev"):
			_cycle_soul(1 if Input.is_action_just_pressed("grimoire_next") else -1)
	if Input.is_action_just_pressed("dash") and _dash_cd <= 0.0:
		_start_dash()
	elif Input.is_action_just_pressed("attack") and not _attack_names.is_empty() and armed:
		_start_attack(_next_stroke if _after_dash else 0, _after_dash)
	elif Input.is_action_just_pressed("interact"):
		_update_focus()
		if _focus:
			_focus.interact(self)
	elif Input.is_action_just_pressed("summon"):
		_update_focus()
		if _focus and _focus.is_in_group("soul_shrines"):
			_focus.interact(self)
		else:
			try_summon()
	elif Input.is_action_just_pressed("drink"):
		try_drink()


# ---------------------------------------------------------------- attack
func _can_link() -> bool:
	return basement_melee and not throws_sticks and _can_attack()


func _can_attack() -> bool:
	return armed and not _attack_names.is_empty() \
		and controls_enabled and not Director.busy and not dead and stun <= 0.0


func _clear_dash_link() -> void:
	_dash_link = 0.0
	_next_stroke = 0
	_after_dash = false


func _start_attack(index: int, lunge := false) -> void:
	_lunging = lunge and _can_link()
	_clear_dash_link()
	state = State.ATTACK
	combo = index
	_combo_buffer = false
	_hit_done = false
	var aim := _input_vector()
	if aim != Vector2.ZERO:
		set_facing(aim)
	if basement_breakable_aim and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var prop_aim := _clicked_basement_prop()
		if prop_aim != Vector2.ZERO:
			set_facing(prop_aim)
	if basement_melee and not basement_breakable_aim:
		var redirect := _basement_attack_direction(aim)
		if redirect != Vector2.ZERO:
			set_facing(redirect)
	elif throws_sticks and aim_assist:
		_lock_aim(aim)
	elif aim == Vector2.ZERO and close_range_assist > 0.0 and UI.touch_mode():
		var nearby := Combat.nearest_enemy_of(self, close_range_assist)
		if nearby:
			var sight := PhysicsRayQueryParameters2D.create(global_position, nearby.global_position, Combat.LAYER_WORLD)
			if get_world_2d().direct_space_state.intersect_ray(sight).is_empty():
				set_facing(nearby.global_position - global_position)
	velocity = Vector2.ZERO if throws_sticks else facing * (420.0 if basement_melee else 300.0)
	if _lunging:
		velocity = facing * 590.0
		FX.ghost(sprite, Color(0.88, 0.74, 1.0, 0.45), 0.13)
	var tempo := (1.42 if index < 2 else 1.26) if basement_melee else 1.0
	play_anim(_attack_names[index], true, tempo * (1.12 if _lunging else 1.0))
	if basement_melee:
		Audio.knate_effort(index >= 2 or _lunging)
		Audio.sfx(["rite_cut", "rite_backhand", "rite_finish"][mini(index, 2)], -3.0, 0.035)
	else:
		Audio.sfx("swing", -2.0, 0.08, 1.0 + index * 0.06)
	attacked.emit(index)


## Elara turns to the nearest foe she can hit (keyboard, pad and touch alike):
## the throw then flies straight at it, however she was facing.
func _lock_aim(held: Vector2) -> void:
	_aim_target = Combat.aim_target(self, STICK_RANGE + 40.0, held)
	if _aim_target == null:
		return
	set_facing(_aim_target.global_position - global_position)
	FX.ring(_aim_target.global_position + Vector2(0, -8), 58.0, Color(1.0, 0.86, 0.5, 0.75), 0.22, 0.6)


func _clicked_basement_prop() -> Vector2:
	var mouse := get_global_mouse_position()
	for b in get_tree().get_nodes_in_group("breakable"):
		if not is_instance_valid(b) or not b.has_method("cursor_over") or not b.cursor_over(mouse):
			continue
		var prop := b as Node2D
		var hit_x := clampf(mouse.x, prop.global_position.x - float(b.width) * 0.5, prop.global_position.x + float(b.width) * 0.5)
		var to := Vector2(hit_x, prop.global_position.y) - global_position
		if to.length_squared() <= 250.0 * 250.0:
			return to
	return Vector2.ZERO


func _basement_attack_direction(aim: Vector2) -> Vector2:
	var best := INF
	var direction := Vector2.ZERO
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if enemy == null or enemy.dead or enemy.guard_interceptor != self:
			continue
		var to := enemy.global_position - global_position
		var distance := to.length()
		if distance < 1.0 or distance > (295.0 if _lunging else 245.0):
			continue
		var dot := facing.dot(to / distance)
		var minimum := 0.65 if aim != Vector2.ZERO else (-0.25 if distance < 125.0 else 0.2)
		# With no movement held, turn back toward a soldier we just passed.
		if _lunging and aim == Vector2.ZERO and distance <= 215.0:
			minimum = -1.01
		if dot < minimum or not Combat.clear_world_path(self, global_position, enemy.global_position):
			continue
		var score := distance + (1.0 - dot) * 100.0
		if score < best:
			best = score
			direction = to
	return direction


func _state_attack(delta: float) -> void:
	var steer := _input_vector() * move_speed * (0.68 if basement_melee else 0.48) if _hit_done else Vector2.ZERO
	velocity = velocity.move_toward(steer, (2400.0 if basement_melee and not _hit_done else 3000.0) * delta)
	var base := velocity
	velocity = base + knock
	move_and_slide()
	velocity = base
	if Input.is_action_just_pressed("attack"):
		_combo_buffer = true
	if Input.is_action_just_pressed("dash") and _dash_cd <= 0.0:
		_start_dash()


func _hit_frame_index() -> int:
	var n := sprite.sprite_frames.get_frame_count(sprite.animation)
	return clampi(int(n * 0.5), 1, n - 1)


func _on_frame_changed() -> void:
	if state == State.ATTACK and not _hit_done and sprite.frame >= _hit_frame_index():
		_hit_done = true
		_do_hit()
	elif state == State.MOVE and _stride_clip(sprite.animation) and not sprite.animation.begins_with("run_raise_"):
		var contact := sprite.frame in [0, 2] if sprite.animation.begins_with("walk_") else sprite.frame in [1, 3]
		if contact and Game.player == self and controls_enabled \
				and not Director.busy and move_input != Vector2.ZERO:
			_steps.land(self)


func _do_hit() -> void:
	var heavy := combo >= 2
	var dmg: int = combo_damage[mini(combo, combo_damage.size() - 1)]
	if throws_sticks:
		_throw_stick(dmg)
		return
	var origin := global_position + Vector2(0, -body_height * 0.4)
	var center := origin + facing * (attack_reach + (28.0 if basement_melee else 0.0))
	var r := (attack_radius + (12.0 if basement_melee else 0.0)) * (1.25 if heavy else 1.0)
	var force := 520.0 if heavy else 340.0
	if basement_melee:
		if not heavy:
			dmg += 1
		force = 750.0 if heavy else 470.0
		if _lunging:
			r += 20.0
			force += 135.0
		var reach := 165.0 if heavy else 132.0
		FX.blade_arc(origin, facing, reach + (20.0 if _lunging else 0.0), heavy, combo == 1)
	var hits := Combat.strike(self, center, r, dmg, force, heavy, [], basement_melee)
	if basement_melee and hits.is_empty() and not Combat.clear_world_path(self, global_position, global_position + facing*155):
		FX.hit_spark(origin + facing*88, Color("b6a4ce"),false)
		Audio.sfx("hit_armor",-18.0,0.04,0.78)
	if not hits.is_empty():
		Game.hitstop((0.109 if heavy else 0.067) if basement_melee else (0.09 if heavy else 0.05))
		Game.shake((0.49 if heavy else 0.28) if basement_melee else (0.35 if heavy else 0.18))
		if basement_melee:
			# One contact per swing even when the blade catches a whole rank.
			Audio.sfx(["rite_clash", "rite_bash", "rite_crush"][mini(combo, 2)], -2.0, 0.045)
		else:
			Audio.sfx("hit_heavy" if heavy else "hit", -1.0)
		if basement_melee and heavy:
			for victim: Actor in hits:
				FX.ring(victim.global_position, 115.0, Color(1.0, 0.71, 0.32, 0.8), 0.24)
	# Also break breakables
	for b in get_tree().get_nodes_in_group("breakable"):
		if not is_instance_valid(b):
			continue
		if b.has_method("in_swing"):
			if b.in_swing(center, r):
				b.hit(self)
		elif (b as Node2D).global_position.distance_to(center) < r + 40.0:
			b.hit(self)


func _throw_stick(damage: int) -> void:
	if not is_instance_valid(Game.level):
		return
	var stick := Projectile.new()
	stick.name = "ElaraStick"
	stick.team = team
	stick.damage = damage
	stick.speed = STICK_SPEED
	stick.lifetime = STICK_RANGE / STICK_SPEED
	stick.source = self
	stick.art_rotation = 0.0
	stick.art_spin = 14.0
	stick.glow_opacity = 0.0
	stick.wall_grace = 0.0
	stick.impact_color = Color(1.0, 0.81, 0.47)
	# Walls are tested along the ground under the stick, the same line the
	# lock-on checks, so a bush behind Elara's head can't eat the throw.
	stick.ground_lift = body_height * 0.32
	Game.level.add_fx(stick)
	var origin := global_position + Vector2(0, -body_height * 0.32)
	var dir := facing
	if is_instance_valid(_aim_target) and not _aim_target.get("dead") and not _aim_target.get("hidden_ambush"):
		dir = Combat.aim_point(_aim_target, origin, STICK_SPEED) - origin
		if dir.length() < 1.0:
			dir = facing
		else:
			set_facing(dir)
	_aim_target = null
	stick.setup(origin, dir, STICK_TEXTURE, Color.WHITE, 0.85)


func _on_anim_finished() -> void:
	if state != State.ATTACK:
		return
	if _combo_buffer and combo + 1 < _attack_names.size():
		_start_attack(combo + 1)
	else:
		if _can_link() and _hit_done and combo + 1 < _attack_names.size():
			_next_stroke = combo + 1
			_dash_link = DASH_LINK_TIME
		state = State.MOVE
		combo = 0


# ------------------------------------------------------------------ dash
func _start_dash() -> void:
	# Dodge immediately. Cancelling before contact must not award a free hit.
	if _can_link() and state == State.ATTACK and _hit_done and combo + 1 < _attack_names.size():
		_next_stroke = combo + 1
	elif not _can_link() or _after_dash:
		_next_stroke = 0
	_dash_link = 0.0
	_after_dash = false
	_lunging = false
	_combo_buffer = _can_attack() and Input.is_action_just_pressed("attack")
	state = State.DASH
	var v := _input_vector()
	_dash_dir = v.normalized() if v != Vector2.ZERO else facing
	set_facing(_dash_dir)
	_dash_t = dash_time
	_dash_cd = dash_cooldown
	iframes = maxf(iframes, dash_time + 0.08)
	_ghost_t = 0.0
	if has_anim("dash_" + dir_name):
		play_anim("dash", true, 0.16 / maxf(dash_time, 0.001))
	else:
		play_anim("run", false, 1.6)
	FX.dust(global_position, Color(0.85, 0.8, 0.75, 0.5), 8)
	Audio.sfx("rite_dash" if basement_melee else "dash", -3.0)


func _state_dash(delta: float) -> void:
	if _can_attack() and Input.is_action_just_pressed("attack"):
		_combo_buffer = true
	_dash_t -= delta
	velocity = _dash_dir * dash_speed
	_ghost_t -= delta
	if _ghost_t <= 0.0 and sprite:
		_ghost_t = 0.03
		FX.ghost(sprite, Color(0.65, 0.5, 1.0, 0.25), 0.085)
	move_and_slide()
	if _dash_t <= 0.0:
		velocity = _input_vector() * move_speed
		state = State.MOVE
		if _can_link():
			_after_dash = true
			_dash_link = DASH_LINK_TIME
			if _combo_buffer:
				_start_attack(_next_stroke, true)
		else:
			_clear_dash_link()
			if _combo_buffer and _can_attack():
				_start_attack(0)
			_combo_buffer = false


# ------------------------------------------------------------- interact
func _update_focus() -> void:
	var best: Node = null
	var best_d := 99999.0
	if controls_enabled and not Director.busy and state != State.DEAD:
		for n in get_tree().get_nodes_in_group("interactables"):
			if not n.get("enabled"):
				continue
			var d := global_position.distance_to((n as Node2D).global_position)
			if d >= float(n.get("radius")):
				continue
			# Free fishing yields to conversations, pickups and exits on the bank.
			if n.is_in_group("bank_fishing"):
				d += 10000.0
			if d < best_d:
				best = n
				best_d = d
	if best != _focus:
		_focus = best
		UI.set_prompt(_focus)


# --------------------------------------------------------------- summon
func try_summon() -> void:
	if not can_summon or not Game.flag("grimoire_awakened"):
		return
	var souls := available_souls()
	if souls.is_empty():
		return
	var kind := str(Game.flag(_selection_key(), souls[0]))
	if kind not in souls:
		kind = souls[0]
	if _summon and is_instance_valid(_summon):
		UI.toast("A soul from the Grimoire is already fighting for you.")
		return
	if not Game.spend_necro(50.0):
		UI.toast("Not enough necrotic energy — strike foes to fill the Grimoire.")
		Audio.sfx("ui_deny")
		return
	var scene_id := "castle_archer" if kind == "dead_archer" and not _snow_book() else kind
	var scene: PackedScene = load("res://scenes/actors/%s.tscn" % scene_id)
	_summon = scene.instantiate()
	if scene_id == "dead_archer" and Game.flag("snow_grimoire_elsin"):
		_summon.display_name = "Captain Elsin"
	var spot := global_position + facing * 110.0
	Game.level.add_actor(_summon, spot)
	_summon.set("leader", self)
	FX.smoke(spot, Color(0.55, 0.25, 0.95, 0.9), 34, 1.3)
	FX.ring(spot, 220.0)
	Game.shake(0.3)
	Audio.sfx("summon")


# --------------------------------------------------------------- damage
func take_hit(hit: Combat.Hit) -> bool:
	if state == State.DEAD or Director.busy:
		return false
	var previous_hp := hp
	# Sheltering behind the Dead Shieldmaiden halves incoming damage.
	if _summon and is_instance_valid(_summon) and _summon.has_method("guards") and _summon.guards(self) and hit.damage > 0:
		hit.damage = maxi(1, hit.damage / 2) if hit.damage > 1 else (0 if randf() < 0.5 else 1)
		if hit.damage == 0:
			FX.hit_spark(global_position + Vector2(0, -100), Color(0.75, 0.9, 1.0))
			Audio.sfx("hit_armor", -6.0)
			return false
	# Only a hit that would land spends the shared shrine ward.
	if hit.damage > 0 and not dead and not invulnerable and iframes <= 0.0 and Game.flag("land_ward_day", -1) == Life.day():
		Game.set_flag("land_ward_day", -1)
		iframes = maxf(0.45, hurt_iframes)
		FX.hit_spark(global_position + Vector2.UP * 80, Color("ffcc64"))
		Audio.sfx("hit_armor", -6.0)
		return false
	var ok := super.take_hit(hit)
	if ok:
		_clear_dash_link()
		_combo_buffer = false
		hit_received.emit(previous_hp - hp, -hit.direction.normalized())
		Game.shake(0.3)
		if not dead:
			Game.hitstop(0.055)
			Audio.sfx("player_hurt", -2.0)
		if state == State.ATTACK:
			state = State.MOVE
	return ok


func _on_hurt(hit: Combat.Hit) -> void:
	if hit.direction != Vector2.ZERO:
		set_facing(-hit.direction)
	if hp <= 0 or stun <= 0.0:
		return
	# Face the impact while the existing physics impulse carries us backwards.
	var reaction := "knockback" if hit.heavy or knock.length() >= 400.0 else "hurt"
	if has_anim(reaction + "_" + dir_name):
		state = State.MOVE
		_lunging = false
		velocity = Vector2.ZERO
		play_anim(reaction, true, 0.22 / stun)


func die() -> void:
	if dead:
		return
	dead = true
	state = State.DEAD
	velocity = Vector2.ZERO
	_hurt_blink = false
	sprite.visible = true
	play_anim("death", true)
	died.emit(self)
	Audio.sfx("player_die")
	Audio.duck_music(-18.0, 0.3)
	if shadow:
		var settle := create_tween().set_trans(Tween.TRANS_SINE)
		settle.tween_property(shadow, "scale", shadow.scale * Vector2(1.65 if absf(facing.x) > 0.7 else 1.3, 1.25), 0.45)
	# Let the final cel settle before the defeat menu pauses the scene.
	await get_tree().create_timer(0.82, false).timeout
	Audio.unduck_music()
	if basement_melee and Game.current_level_id == "prologue":
		UI.toast("Knate fell. Retrying…")
		await get_tree().create_timer(1.0,false).timeout
		if not Game.transitioning and Game.player == self:
			Game.respawn()
	else:
		UI.show_defeat()


func cancel_combat() -> void:
	_clear_dash_link()
	_combo_buffer = false
	move_input = Vector2.ZERO
	if state == State.ATTACK or state == State.DASH:
		state = State.MOVE
		_lunging = false
		velocity = Vector2.ZERO
		play_anim("idle")


func set_controls(enabled: bool) -> void:
	controls_enabled = enabled
	if not enabled:
		cancel_combat()


# ---------------------------------------------------------------- healing
## Sweet Fresh Water — Elara's berry brew. Restores 6 vitality, and because
## a true cook's food feeds the dead too, it also refills part of the Grimoire.
const WATER_HEAL := 6
const WATER_NECRO := 25.0


func try_drink() -> void:
	if character_id != "knate" or dead:
		return
	if Game.item_count("water") <= 0:
		return
	var feeds_book: bool = Game.flag("grimoire_awakened") and Game.necro < Game.necro_max
	if hp >= max_hp and not feeds_book:
		Audio.sfx("ui_deny", -6.0)
		UI.toast("Already at full health.", ThemeBuilder.MUTED)
		return
	Game.remove_item("water")
	heal(WATER_HEAL)
	if feeds_book:
		Game.add_necro(WATER_NECRO)
		FX.ring(global_position + Vector2(0, -60), 200.0, Color(0.7, 0.4, 1.0, 1.0), 0.5)
	Audio.sfx("heal")
	flash(Color(0.6, 1.0, 0.7), 0.35)
	FX.ring(global_position + Vector2(0, -60), 160.0, Color(0.5, 1.0, 0.6, 1.0), 0.6)
	FX.hit_spark(global_position + Vector2(0, -110), Color(0.7, 1.0, 0.8))
	var left := Game.item_count("water")
	UI.toast("Sweet Fresh Water — tastes like Elara's kitchen.  (%d/%d left)" % [left, Game.flask_slots()], ThemeBuilder.LEAF)


const CASTLE_SLOTS := ["dead_swordsman", "dead_archer", "dead_spearman"]
const SNOW_SLOTS := ["dead_swordsman", "dead_archer", "dead_shieldmaiden"]

func _snow_book() -> bool:
	return Game.current_level_id.begins_with("snow_")

func _slots() -> Array:
	return SNOW_SLOTS if _snow_book() else CASTLE_SLOTS

func _selection_key() -> String:
	return "snow_summon" if _snow_book() else "castle_summon"

func available_souls() -> Array[String]:
	var result: Array[String] = []
	if _snow_book():
		result.append("dead_swordsman")
		if Game.flag("snow_archer_bound"):
			result.append("dead_archer")
		if Game.flag("snow_shield_bound"):
			result.append("dead_shieldmaiden")
	else:
		for kind in CASTLE_SLOTS:
			if Game.flag("bound_" + kind):
				result.append(kind)
	return result

func _select_soul(kind: String) -> void:
	if kind not in available_souls():
		UI.toast("This soul is not bound to the Grimoire yet.")
		return
	Game.set_flag(_selection_key(), kind)
	UI.toast("Grimoire: " + soul_name(kind))


## The name shown for a soul. In Episode II the archer and shield pages belong
## to Captain Elsin and Captain Runa, not the castle's nameless dead.
func soul_name(kind: String) -> String:
	if _snow_book():
		if kind == "dead_archer" and Game.flag("snow_grimoire_elsin"):
			return "Captain Elsin"
		if kind == "dead_shieldmaiden":
			return "Captain Runa"
	return kind.capitalize()

func _cycle_soul(step: int) -> void:
	var souls := available_souls()
	if souls.is_empty():
		return
	var current := souls.find(str(Game.flag(_selection_key(), souls[0])))
	_select_soul(souls[wrapi(current + step, 0, souls.size())])
