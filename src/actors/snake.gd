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


func _tick(delta: float) -> void:
	_flinch = maxf(0.0, _flinch - delta)
	super._tick(delta)


## Snakes are drawn facing left and right (the green one also up and down).
## Without a match for the facing, use the side the snake leans towards.
func play_anim(base: String, restart := false, speed := 1.0) -> String:
	if _flinch > 0.0 and base in ["idle", "run"] and state != S.ATTACK:
		base = "hurt"
	if sprite == null or sprite.sprite_frames == null:
		return ""
	var n := base + "_" + dir_name
	if not has_anim(n):
		n = base + ("_left" if facing.x < 0.0 else "_right")
		if not has_anim(n):
			return super.play_anim(base, restart, speed)
	sprite.flip_h = false
	sprite.speed_scale = speed
	if sprite.animation != n or restart or not sprite.is_playing():
		sprite.play(n)
		if restart:
			sprite.frame = 0
	return n


func _on_hurt(hit: Combat.Hit) -> void:
	if state != S.ATTACK and has_anim("hurt_left"):
		_flinch = flinch_time
		play_anim("hurt", true)
	super._on_hurt(hit)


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
